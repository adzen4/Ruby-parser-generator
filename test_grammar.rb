require './grammar.rb'
require 'minitest/autorun'

class TestGrammar < Minitest::Test
  GRAMMAR = Grammar.new({
    program: [
      %i[statement end]
    ],
    statement: [
      %i[print_statement],
      %i[var_assignment]
    ],
    print_statement: [
      %i[print expression]
    ],
    var_assignment: [
      %i[identifier eq expression]
    ],
    expression: [
      %i[atom rest_expression]
    ],
    rest_expression: [
      %i[],
      %i[operator expression]
    ],
    atom: [
      %i[identifier],
      %i[number],
      %i[lparen expression rparen]
    ],
    operator: [
      %i[plus],
      %i[minus],
      %i[times],
      %i[divide]
    ]
  })

  FIRST_SET = {
    plus: Set[:plus],
    minus: Set[:minus],
    times: Set[:times],
    divide: Set[:divide],
    number: Set[:number],
    identifier: Set[:identifier],
    lparen: Set[:lparen],
    rparen: Set[:rparen],
    eq: Set[:eq],
    end: Set[:end],
    print: Set[:print],

    operator: Set[:plus, :minus, :times, :divide],
    atom: Set[:lparen, :identifier, :number],
    rest_expression: Set[:plus, :minus, :times, :divide],
    expression: Set[:lparen, :identifier, :number],
    print_statement: Set[:print],
    var_assignment: Set[:identifier],
    statement: Set[:print, :identifier],
    program: Set[:print, :identifier]
  }

  def test_first_set_throws_on_illegal_symbol
    assert_raises(ArgumentError) do
      GRAMMAR.first_set :i_dont_exist_and_this_should_be_illegal
    end
  end

  def test_follow_set_throws_on_illegal_symbol
    assert_raises(ArgumentError) do
      GRAMMAR.follow_set :i_als_dont_exist_and_this_should_also_be_illegal
    end
  end

  GRAMMAR.symbols.each do |symbol|
    define_method "test_#{symbol}_first_set".to_sym do
      assert_equal FIRST_SET[symbol], GRAMMAR.first_set(symbol)
    end
  end

  FOLLOW_SET = {
    operator: Set[:lparen, :number, :identifier],
    atom: Set[:end, :plus, :minus, :times, :divide, :rparen],
    expression: Set[:end, :rparen],
    var_assignment: Set[:end],
    print_statement: Set[:end],
    statement: Set[:end],
    rest_expression: Set[:end, :rparen],
    program: Set[],
  }

  GRAMMAR.non_terminals.each do |non_terminal|
    define_method "test_#{non_terminal}_follow_set".to_sym do
      assert_equal FOLLOW_SET[non_terminal], GRAMMAR.follow_set(non_terminal)
    end
  end
end
