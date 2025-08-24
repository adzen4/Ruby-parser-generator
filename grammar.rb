class Grammar
  def initialize(rules)
    @rules = rules
  end

  def terminals
    if @terminals == nil
      @terminals = symbols.filter {|s| @rules[s] == nil}.to_set
    end
    return @terminals
  end

  def non_terminals
    if @non_terminals == nil
      @non_terminals = symbols.filter {|s| @rules[s] != nil}.to_set
    end
    return @non_terminals
  end

  def terminal?(x)
    terminals.include? x
  end

  def non_terminal?(x)
    non_terminals.include? x
  end

  def symbols
    if @symbols == nil
      @symbols = Set[]
      @rules.each_pair do |left, right|
        @symbols << left
        right.each do |alternative|
          alternative.each do |symbol|
            @symbols << symbol
          end
        end
      end
    end

    return @symbols
  end

  def symbol?(item)
    symbols.include? item
  end

  def possibly_empty?(item)
    if terminal? item
      return false
    elsif non_terminal? item
      @rules[item].each do |alternative|
        return true if possibly_empty?(alternative)
      end
      return false
    elsif item.is_a? Enumerable
      item.each do |symbol|
        return false unless possibly_empty?(symbol)
      end
      # we tried them all, and they can all be empty.
      return true
    else
      raise ArgumentError.new("#{item.inspect} should be a terminal, non_terminal or an Enumerable")
    end
  end

  def alternative_tails
    if @alternative_tails == nil
      @alternative_tails = Set[]
      @rules.each_value do |alternatives|
        alternatives.each do |alternative|
          @alternative_tails << alternative
          (1...alternative.length-1).each do |i|
            @alternative_tails << alternative[i..]
          end
        end
      end
    end
    return @alternative_tails
  end

  # item can be terminal, non-terminal, or an alternative (tail)
  def first_set(item)
    unless terminal?(item) || non_terminal?(item) || item.is_a?(Enumerable)
      raise ArgumentError.new "#{item.inspect} should be a terminal, non_terminal, or an Enumerable"
    end
    if @first_set == nil
      @first_set = {}

      terminals.each { |t| @first_set[t] = Set[t] }
      non_terminals.each { |n| @first_set[n] = Set[]}
      alternative_tails.each { |t| @first_set[t] = Set[]}

      done = false
      until done
        done = true

        @rules.each_pair do |non_terminal, alternatives|
          alternatives.each do |alternative|
            diff = @first_set[alternative] - @first_set[non_terminal]
            unless diff.empty?
              done = false
              @first_set[non_terminal] |= @first_set[alternative]
            end
          end
        end
      
        alternative_tails.each do |tail|
          next if tail.empty?

          diff = @first_set[tail[0]] - @first_set[tail]
          unless diff.empty?
            @first_set[tail] |= @first_set[tail[0]]
            done = false
          end

          if possibly_empty?(tail[0]) && tail.length > 1
            diff = @first_set[tail[1..]] - @first_set[tail]
            unless diff.empty?
              done = false
              @first_set[tail] |= @first_set[tail[1..]]
            end
          end
        end
      end
    end

    return @first_set[item]
  end

  def follow_set(item)
    unless symbol? item
      raise ArgumentError.new "#{item.inspect} should be a symbol"
    end
    if @follow_set == nil
      @follow_set = {}

      symbols.each { |s| @follow_set[s] = Set[] }

      done = false
      until done
        done = true
        @rules.each_pair do |left, right|
          right.each do |alternative|
            next if alternative.empty?

            (0...alternative.length).each do |i|
              if i == alternative.length-1 || possibly_empty?(alternative[i + 1..])
                diff = @follow_set[left] - @follow_set[alternative[i]]
                unless diff.empty?
                  done = false
                  @follow_set[alternative[i]] |= @follow_set[left]
                end
              end

              unless i == 0
                diff = first_set(alternative[i]) - @follow_set[alternative[i - 1]]
                unless diff.empty?
                  done = false
                  @follow_set[alternative[i - 1]] |= first_set(alternative[i])
                end
              end
            end
          end
        end
      end
    end

    return @follow_set[item]
  end

  def prediction(non_terminal, terminal)
    unless non_terminal? non_terminal
      raise ArgumentError.new "#{non_terminal} should be a non-terminal"
    end

    unless terminal? terminal
      raise ArgumentError.new "#{terminal} should be a terminal"
    end

    predictions = []

    if possibly_empty?(non_terminal) && follow_set(non_terminal).include?(terminal)
      predictions << [non_terminal]
    else
      @rules[non_terminal].each do |alternative|
        if first_set(alternative).include?(terminal)
          predictions << alternative
        end
      end
    end


    if predictions.length > 1
      raise "Multiple predictions: #{predictions}"
    end

    return predictions.empty? ? [] : predictions.first
  end
end
