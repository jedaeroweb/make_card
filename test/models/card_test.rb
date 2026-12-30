require "test_helper"

class CardTest < ActiveSupport::TestCase
  test "카드를 만들면 메인 뒤에 기본 요소가 하나씩 들어간다" do
    card = create_card

    assert_equal CardBlock::TYPES, card.card_blocks.reload.map(&:blockable_type)
    assert_equal :main, card.sections.first
  end

  test "지난 일시로도 만들고 고칠 수 있다" do
    card = create_card(event_time: 1.year.ago)

    assert card.update(event_time: 2.years.ago)
  end

  test "일시와 제목은 비울 수 없다" do
    card = create_card

    assert_not card.update(event_time: nil)
    assert_not card.update(title: "")
  end

  test "추가한 요소는 맨 아래에 붙는다" do
    card = create_card
    block = card.add_block!("Gallery")

    assert_equal block.id, section_ids(card).last
  end

  test "메인이 맨 뒤일 때 마지막 블록을 지우고 추가해도 메인보다 뒤에 붙는다" do
    card = create_card
    card.update!(main_position: card.card_blocks.count)
    card.card_blocks.reload.last.blockable.destroy!
    block = Card.find(card.id).add_block!("Notice")

    assert_equal ["main", block.id], section_ids(card).last(2)
  end

  test "모르는 종류의 요소는 추가하지 않는다" do
    card = create_card

    assert_no_difference("CardBlock.count") { assert_raises(ArgumentError) { card.add_block!("User") } }
  end
end
