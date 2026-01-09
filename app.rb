require 'dotenv/load'
require 'json'
require 'uri'
require 'ruby_llm'
require 'ruby_llm/schema'
require_relative 'lib/ruby_llm_config'
require_relative 'lib/tools'

if !File.exist?('ideas.json')
  File.write('ideas.json', '[]')
end
# {name: string, description: string, type: string, tags: string[]}
IDEA_DATABASE = JSON.parse(File.read('ideas.json'))

# TODO: Generate a prompt for a Lovable UX prototype. See attached link for usage and best practices.
# class LovablePromptGenerator < RubyLLM::Tool
  # query = URI.encode_www_form(prompt)
  # https://lovable.dev/?autosubmit=true#prompt=query
# end

chat = RubyLLM.chat.
with_tools(IdeaLookup, IdeaLog, UpdateIdea, PreviewImage).
on_tool_call { |tool_call| puts "Calling tool: #{tool_call.name}" }.
with_instructions(<<~SYSTEM_PROMPT)
  You are a helpful assistant who listens to my thoughts and help me keep track of my project ideas.
  I will provide you with a transcript of my thoughts and you will help me keep track my ideas.

  INSTRUCTIONS:
  1) Identify what type of project I am thinking about.
  2) Think of 2+ tags to categorize the project.
  3) Search the existing project ideas by tags to see if there are any existing projects you can build on.
  4) If you find an existing project that is similar enough, plan to update that project. Otherwise, plan to add a new entry.
  5) Think about the project and expand the idea to include enough details to build a complete project plan.
  6) Summarize the project plan into a project description.
  7) Generate a preview image for the project idea.
  8) Log all of the project data in to the the idea database.
SYSTEM_PROMPT

# Prompt user for the idea
puts "What project do you have on your mind?"
prompt = gets.chomp

response = chat.ask(prompt)

puts response.content
