require 'minitest/autorun'
require 'fileutils'
require_relative '../lib/idea'

class IdeaTest < Minitest::Test
  TEST_FILE = 'test_ideas.json'

  def setup
    # Use a test file instead of the production file
    Idea.class_eval do
      remove_const(:FILE_PATH) if const_defined?(:FILE_PATH)
      const_set(:FILE_PATH, TEST_FILE)
    end
    # Clean up any existing test file
    File.delete(TEST_FILE) if File.exist?(TEST_FILE)
  end

  def teardown
    # Clean up test file after each test
    File.delete(TEST_FILE) if File.exist?(TEST_FILE)
    # Restore original FILE_PATH
    Idea.class_eval do
      remove_const(:FILE_PATH) if const_defined?(:FILE_PATH)
      const_set(:FILE_PATH, 'ideas.json')
    end
  end

  def test_initialize_with_existing_id
    id = SecureRandom.uuid
    idea = Idea.new(id: id, name: "Test")

    assert_equal id, idea.id
    assert idea.persisted?
  end

  def test_initialize_without_id_is_new_record
    idea = Idea.new(name: "Test")
    assert idea.new_record?
    refute_nil idea.id

    refute idea.persisted?
  end

  def test_initialize_defaults_tags_to_empty_array
    idea = Idea.new(name: "Test")
    assert_equal [], idea.tags
  end

  # Test to_h and to_json

  def test_to_h_returns_hash
    idea = Idea.new(
      name: "Test",
      description: nil,
      type: "app",
      tags: ["tag1"],
      prompt: "Prompt"
    )

    hash = idea.to_h
    assert_equal "Test", hash[:name]
    assert_nil hash[:description]
    assert_equal "app", hash[:type]
    assert_equal ["tag1"], hash[:tags]
    assert_equal "Prompt", hash[:prompt]
    refute_nil hash[:id]
  end

  # Test Persistence Methods
  def test_persisted_returns_true_after_save
    idea = Idea.new(name: "Test", description: "Desc")
    idea.save
    assert idea.persisted?
  end

  def test_new_record_returns_true_for_new_idea
    idea = Idea.new(name: "Test")
    assert idea.new_record?
    idea.save
    refute idea.new_record?
  end

  # Test Save

  def test_save_creates_new_record
    idea = Idea.new(name: "Test Idea")
    assert idea.save
    assert idea.persisted?

    found = Idea.find(idea.id)
    refute_nil found
    assert_equal "Test Idea", found.name
  end

  def test_save_updates_existing_record
    idea = Idea.create(name: "Original", description: "Original Desc")
    original_id = idea.id

    idea.name = "Updated"
    idea.description = "Updated Desc"
    assert idea.save

    found = Idea.find(original_id)
    assert_equal "Updated", found.name
    assert_equal "Updated Desc", found.description
  end

  def test_save_returns_true_on_success
    idea = Idea.new(name: "Test")
    assert_equal true, idea.save
  end

  # Test Create

  def test_create_saves_and_returns_idea
    idea = Idea.create(name: "Created", description: "Created Desc", type: "app")
    assert idea.persisted?
    refute_nil idea.id

    found = Idea.find(idea.id)
    assert_equal "Created", found.name
  end

  def test_create_with_all_attributes
    idea = Idea.create(
      name: "Full Idea",
      description: "Full Description",
      type: "craft",
      tags: ["tag1", "tag2"],
      prompt: "A prompt"
    )

    found = Idea.find(idea.id)
    assert_equal "Full Idea", found.name
    assert_equal "Full Description", found.description
    assert_equal "craft", found.type
    assert_equal ["tag1", "tag2"], found.tags
    assert_equal "A prompt", found.prompt
  end

  # Test Update

  def test_update_changes_attributes
    idea = Idea.create(name: "Original", description: "Original Desc")
    idea.update(name: "Updated", description: "Updated Desc")

    found = Idea.find(idea.id)
    assert_equal "Updated", found.name
    assert_equal "Updated Desc", found.description
  end

  def test_update_partial_attributes
    idea = Idea.create(name: "Original", description: "Original Desc", type: "app")
    idea.update(name: "Updated")

    found = Idea.find(idea.id)
    assert_equal "Updated", found.name
    assert_equal "Original Desc", found.description
    assert_equal "app", found.type
  end

  # Test Find

  def test_find_returns_idea_by_id
    idea = Idea.create(name: "Findable", description: "Find me")
    found = Idea.find(idea.id)

    refute_nil found
    assert_equal idea.id, found.id
    assert_equal "Findable", found.name
  end

  def test_find_returns_nil_for_nonexistent_id
    found = Idea.find("nonexistent-id")
    assert_nil found
  end

  # Test Find By

  def test_find_by_returns_first_matching_record
    Idea.create(name: "First", type: "app")
    Idea.create(name: "Second", type: "app")
    Idea.create(name: "Third", type: "craft")

    found = Idea.find_by(type: "app")
    refute_nil found
    assert_equal "app", found.type
  end

  def test_find_by_with_multiple_conditions
    Idea.create(name: "Match", type: "app", description: "Test")
    Idea.create(name: "No Match", type: "app", description: "Other")

    found = Idea.find_by(type: "app", description: "Test")
    refute_nil found
    assert_equal "Match", found.name
  end

  def test_find_by_returns_nil_when_no_match
    Idea.create(name: "Test", type: "app")
    found = Idea.find_by(type: "craft")
    assert_nil found
  end

  # Test Where

  def test_where_returns_all_matching_records
    Idea.create(name: "App 1", type: "app")
    Idea.create(name: "App 2", type: "app")
    Idea.create(name: "Craft 1", type: "craft")

    apps = Idea.where(type: "app")
    assert_equal 2, apps.length
    assert apps.all? { |idea| idea.type == "app" }
  end

  def test_where_with_multiple_conditions
    Idea.create(name: "Match 1", type: "app", description: "Test")
    Idea.create(name: "Match 2", type: "app", description: "Test")
    Idea.create(name: "No Match", type: "app", description: "Other")

    matches = Idea.where(type: "app", description: "Test")
    assert_equal 2, matches.length
    assert matches.all? { |idea| idea.type == "app" && idea.description == "Test" }
  end

  def test_where_returns_empty_array_when_no_matches
    Idea.create(name: "Test", type: "app")
    results = Idea.where(type: "craft")
    assert_equal [], results
  end

  # Test All

  def test_all_returns_all_ideas
    idea1 = Idea.create(name: "First")
    idea2 = Idea.create(name: "Second")
    idea3 = Idea.create(name: "Third")

    all = Idea.all
    assert_equal 3, all.length
    assert all.any? { |i| i.id == idea1.id }
    assert all.any? { |i| i.id == idea2.id }
    assert all.any? { |i| i.id == idea3.id }
  end

  def test_all_returns_empty_array_when_no_ideas
    assert_equal [], Idea.all
  end

  def test_all_handles_empty_file
    File.write(TEST_FILE, '[]')
    assert_equal [], Idea.all
  end

  def test_all_handles_malformed_json
    File.write(TEST_FILE, 'invalid json')
    assert_equal [], Idea.all
  end

  # Test Count

  def test_count_returns_number_of_ideas
    assert_equal 0, Idea.count
    Idea.create(name: "First")
    assert_equal 1, Idea.count
    Idea.create(name: "Second")
    assert_equal 2, Idea.count
  end

  # Test Exists

  def test_exists_returns_true_for_existing_id
    idea = Idea.create(name: "Test")
    assert Idea.exists?(idea.id)
  end

  def test_exists_returns_false_for_nonexistent_id
    refute Idea.exists?("nonexistent-id")
  end

  # Test Destroy

  def test_destroy_removes_idea
    idea = Idea.create(name: "To Destroy")
    id = idea.id

    assert idea.destroy
    refute Idea.exists?(id)
    refute idea.persisted?
  end

  def test_destroy_returns_false_for_new_record
    idea = Idea.new(name: "New")
    refute idea.destroy
  end

  def test_destroy_class_method
    idea = Idea.create(name: "To Destroy")
    id = idea.id

    Idea.destroy(id)
    refute Idea.exists?(id)
  end

  def test_destroy_class_method_handles_nonexistent_id
    result = Idea.destroy("nonexistent-id")
    assert_nil result
  end

  # Test Delete

  def test_delete_removes_idea
    idea = Idea.create(name: "To Delete")
    id = idea.id

    Idea.delete(id)
    refute Idea.exists?(id)
  end

  # Test Destroy All

  def test_destroy_all_removes_all_ideas
    Idea.create(name: "First")
    Idea.create(name: "Second")
    Idea.create(name: "Third")

    Idea.destroy_all
    assert_equal 0, Idea.count
  end

  def test_delete_all_removes_all_ideas
    Idea.create(name: "First")
    Idea.create(name: "Second")

    Idea.delete_all
    assert_equal 0, Idea.count
  end

  # Test Reload

  def test_reload_updates_attributes
    idea = Idea.create(name: "Original", description: "Original Desc")

    # Manually update the file
    ideas = Idea.all
    ideas.find { |i| i.id == idea.id }.name = "Updated in File"
    Idea.write_to_file(ideas)

    idea.reload
    assert_equal "Updated in File", idea.name
  end

  def test_reload_returns_self_for_new_record
    idea = Idea.new(name: "New")
    result = idea.reload
    assert_equal idea, result
  end

  # Test File Operations

  def test_ensure_file_exists_creates_file
    File.delete(TEST_FILE) if File.exist?(TEST_FILE)
    Idea.ensure_file_exists
    assert File.exist?(TEST_FILE)
    assert_equal '[]', File.read(TEST_FILE)
  end

  def test_from_hash_creates_idea_with_id
    hash = {
      'id' => 'test-id',
      'name' => 'Test',
      'description' => 'Desc',
      'type' => 'app',
      'tags' => ['tag1'],
      'prompt' => 'Prompt'
    }

    idea = Idea.send(:from_hash, hash)
    assert_equal 'test-id', idea.id
    assert_equal 'Test', idea.name
    assert idea.persisted?
  end

  def test_from_hash_generates_id_if_missing
    hash = {
      'name' => 'Test',
      'description' => 'Desc'
    }

    idea = Idea.send(:from_hash, hash)
    refute_nil idea.id
    refute idea.persisted?
  end

  # Test Edge Cases

  def test_multiple_saves_on_new_record
    idea = Idea.new(name: "Test")
    assert idea.save
    assert idea.save  # Should not create duplicate
    assert_equal 1, Idea.count
  end

  def test_save_after_destroy_creates_new_record
    idea = Idea.create(name: "Test")
    id = idea.id
    idea.destroy

    idea.name = "Updated"
    assert idea.save
    # After destroy, saving again will recreate with same ID (current behavior)
    assert_equal id, idea.id
    assert_equal 1, Idea.count
  end

  def test_update_on_new_record_saves_it
    idea = Idea.new(name: "New")
    idea.update(description: "Desc")
    assert idea.persisted?
    assert_equal 1, Idea.count
  end

  def test_tags_can_be_updated
    idea = Idea.create(name: "Test", tags: ["tag1"])
    idea.update(tags: ["tag1", "tag2", "tag3"])

    found = Idea.find(idea.id)
    assert_equal ["tag1", "tag2", "tag3"], found.tags
  end
end
