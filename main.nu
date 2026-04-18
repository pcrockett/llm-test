#!/usr/bin/env -S -- nu --stdin

# i manually increased context window from ollama's default 4k to 32k
# TODO: don't hard-code
# TODO: specify context size via API
const MODEL = "gemma4:e2b-32k"

const ME = path self
let THIS_DIR = $ME | path dirname
let TOOLS_DIR = $THIS_DIR | path join tools

def main [prompt?: string, --stdin]: nothing -> nothing {
  let prompt = if $stdin { $in } else { $prompt }
  let tools = find-tools
  let tool_manifests = $tools | get manifest

  mut context = [{
    role: "user"
    content: ($prompt | default { prompt user })
  }]

  while (true) {
    let payload = {
      model: $MODEL
      messages: $context
      stream: false
      tools: $tool_manifests
    }
    "Processing..." | log verbose
    let response = $payload | post-chat
    $context = ($context | append $response.message)

    if ($response.message.content | is-not-empty) {
      $response.message.content | print
    }

    let tool_calls = $response.message | get --optional tool_calls
    let tool_results = if ($tool_calls | is-empty) {
      []
    } else {
      $response.message.tool_calls | each { call-tool $tools }
    }
    $context = ($context | append $tool_results)

    let finished = $response.done and ($tool_calls | is-empty)
    if ($finished) {
      if ($prompt | is-not-empty) {
        # user provided a prompt at the CLI; non-interactive use case. we're done.
        exit 0
      }

      # user is expecting an interactive chat
      let prompt = prompt user
      $context = (
        $context | append { role: "user", content: $prompt }
      )
    }
  }
}

def find-tools []: nothing -> list<record> {
  (
    ls $TOOLS_DIR
    | where { $in.type == "file" }
    | each {|file|
      {
        name: ($file.name | path basename)
        path: ($file.name | path expand)
      }
    }
    | each {|tool|
      let discovery = (^$tool.path discover | from json)
      let manifest = {
        type: function
        function: {
          name: $tool.name
          description: $discovery.description
          parameters: $discovery.parameters
        }
      }
      $tool | upsert "manifest" $manifest
    }
  )
}

def post-chat []: record -> record {
  let host = $env | get --optional OLLAMA_HOST | default "localhost:11434"
  (
    $in
    | to json
    | http post $"http://($host)/api/chat"
      --content-type "application/json"
  )
}

def call-tool [available_tools: list<record>]: record -> record {
  let $call = $in
  let tool = $available_tools | where { $in.name == $call.function.name } | first
  if ($tool | is-empty) {
    error make {msg: $"LLM tried to call tool `($call.function.name)` but no tool exists with that name."}
  }

  let tool_arguments = $call.function.arguments | to json
  $"Calling `($tool.name)` with arguments:" | log verbose
  $tool_arguments | log verbose
  let tool_result = $tool_arguments | ^$tool.path
  let response = {
    role: "tool",
    content: $tool_result,
    tool_call_id: $call.id
  }
  $response
}

def "log verbose" []: string -> nothing {
  $"(ansi dark_gray)($in)(ansi reset)" | print
  ignore
}

def "prompt user" []: nothing -> string {
  input "> "
}
