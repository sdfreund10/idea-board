require 'json'
require 'securerandom'

class Idea
  attr_accessor :id, :name, :description, :type, :tags, :prompt

  FILE_PATH = 'ideas.json'

  def initialize(**params)
    @id = params[:id] || SecureRandom.uuid
    @name = params[:name]
    @description = params[:description]
    @type = params[:type]
    @tags = params[:tags] || []
    @prompt = params[:prompt]
    @persisted = params[:id] ? true : false
  end

  def to_h
    {
      id: @id,
      name: @name,
      description: @description,
      type: @type,
      tags: @tags,
      prompt: @prompt
    }.compact
  end

  def to_json
    JSON.pretty_generate(to_h)
  end

  # Instance Methods

  def persisted?
    @persisted
  end

  def new_record?
    !persisted?
  end

  def save
    if persisted?
      update_record
    else
      create_record
    end
    @persisted = true
    true
  rescue
    false
  end

  def update(**attributes)
    attributes.each do |key, value|
      send("#{key}=", value) if respond_to?("#{key}=")
    end
    save
  end

  def destroy
    return false unless persisted?

    ideas = self.class.all
    ideas.reject! { |idea| idea.id == @id }
    self.class.write_to_file(ideas)
    @persisted = false
    true
  rescue
    false
  end

  def reload
    return self unless persisted?

    found = self.class.find(@id)
    if found
      @name = found.name
      @description = found.description
      @type = found.type
      @tags = found.tags
      @prompt = found.prompt
    end
    self
  end

  # Class Methods - Query Interface

  def self.all
    ensure_file_exists
    data = JSON.parse(File.read(FILE_PATH))
    data.map { |idea_data| from_hash(idea_data) }
  rescue JSON::ParserError
    []
  end

  def self.find(id)
    all.find { |idea| idea.id == id }
  end

  def self.find_by(**conditions)
    all.find { |idea| conditions.all? { |key, value| idea.send(key) == value } }
  end

  def self.where(**conditions)
    all.select { |idea| conditions.all? { |key, value| idea.send(key) == value } }
  end

  def self.count
    all.count
  end

  def self.exists?(id)
    !!find(id)
  end

  def self.create(**attributes)
    idea = new(**attributes)
    idea.save
    idea
  end

  def self.create!(**attributes)
    idea = new(**attributes)
    raise "Failed to save idea" unless idea.save
    idea
  end

  def self.destroy(id)
    idea = find(id)
    idea&.destroy
  end

  def self.destroy_all
    write_to_file([])
  end

  def self.delete(id)
    destroy(id)
  end

  def self.delete_all
    destroy_all
  end

  def self.find_matching_tags(tags)
    matches = all.select do |idea|
      idea.tags.any? { |tag| tags.include?(tag) }
    end
    matches.sort_by { |idea| idea.tags.count { |tag| tags.include?(tag) } }.reverse
  end

  # Private Methods

  private

  def create_record
    ideas = self.class.all
    ideas << self
    self.class.write_to_file(ideas)
  end

  def update_record
    ideas = self.class.all
    index = ideas.find_index { |idea| idea.id == @id }
    if index
      ideas[index] = self
      self.class.write_to_file(ideas)
    else
      create_record
    end
  end

  def self.from_hash(hash)
    # Handle both old format (no id) and new format (with id)
    hash = hash.dup

    new(
      id: hash['id'],
      name: hash['name'],
      description: hash['description'],
      type: hash['type'],
      tags: hash['tags'],
      prompt: hash['prompt']
    )
  end

  def self.write_to_file(ideas)
    ensure_file_exists
    File.write(
      FILE_PATH,
      JSON.pretty_generate(ideas.map(&:to_h))
    )
  end

  def self.ensure_file_exists
    File.write(FILE_PATH, '[]') unless File.exist?(FILE_PATH)
  end
end
