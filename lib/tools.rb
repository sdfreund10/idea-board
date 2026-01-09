require 'ruby_llm'
require 'json'
require 'uri'
require_relative 'idea'
require_relative 'ruby_llm_config'
require 'debug'

class IdeaLookup < RubyLLM::Tool
  description "Search for existing projects that match the provided tags. Returns top matching ideas."

  params do
    string :tags, description: "Categories of tags to search with."
  end

  def execute(tags:)
    # Fuzzy search to return the best match
    Idea.find_matching_tags(tags).map(&:to_h)
  end
end

# CREATE
class IdeaLog  < RubyLLM::Tool
  description "Adds a new project idea to the database."

  params do
    string :name, description: "The idea to log"
    string :description, description: "The description of the idea"
    string :type, enum: ["app", "craft", "other"]
    array :tags, of: :string, description: "Tags to assist lookup"
    string :prompt, description: "A concise prompt describing the primary functionality of the web app."
  end

  def execute(name:, description:, type:, tags:, prompt: nil)
    idea = Idea.create(name: name, description: description, type: type, tags: tags, prompt: prompt)
    { success: true, idea: idea.to_h }
  end
end

# UPDATE
class UpdateIdea < RubyLLM::Tool
  description "Updates an existing project idea in the database."

  params do
    string :name, description: "The idea to update"
    string :description, description: "The description of the idea"
    string :type, enum: ["app", "craft", "other"]
    string :prompt, description: "A concise prompt describing the primary functionality of the web app."
  end

  def execute(name:, description:, type:, prompt: nil)
    idea = Idea.find_by(name: name)
    if idea
      idea.update(description: description, type: type, prompt: prompt)
      { success: true, idea: idea.to_h }
    else
      { success: false, error: "Idea not found" }
    end
  end
end

class PreviewImage < RubyLLM::Tool
  description "Generates a preview image for the project idea."

  params do
    string :id, description: "ID of the corresponding Idea record."
    string :description, description: "A concise description of the project idea."
    string :details, description: "Describes the details of the project, including style and functionality if relevant."
  end


  def execute(id:, description:, details:)
    # Generate a preview image using the description and prompt
    system_prompt = <<~SYSTEM_PROMPT
      SYSTEM INSTRUCTIONS:
      - You are a helpful assistant that generates preview images for project ideas.
      - You will be given details about a project the user is think about. Your goal is to generate a preview of the image to help solidify the idea.
      - The project may be a software application or a physical craft project.
        - Software projects should be stylized like a mockup in Figma or similar design tools.
        - Craft projects should be stylized like a photo of the actual project.
    SYSTEM_PROMPT

    user_prompt = <<~USER_PROMPT
      USER INPUT:
      - Description: #{description}
      - Details: #{details}
    USER_PROMPT
    chat = RubyLLM.chat(model: 'gemini-2.5-flash-image').with_instructions(system_prompt)

    response = chat.ask(user_prompt)

    # save generate image to a file
    save_location = "images/#{id}.png"
    response.content[:attachments].first.save(save_location)
    puts "Image URL: #{save_location}"
    { success: true, response: response.content[:text], save_location: save_location }
  end
end
