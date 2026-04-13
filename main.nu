#!/usr/bin/env nu

const ME = path self
let THIS_DIR = $ME | path dirname
let TOOLS_DIR = $THIS_DIR | path join tools

def main [prompt: string]: nothing -> nothing {
  let tools = (
    ls $TOOLS_DIR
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

  let tool_manifests = $tools | get manifest

  let initial_message = {
    role: "user",
    content: $prompt
  }

  let payload = {
    model: "gemma4:e2b-32k",
    messages: [$initial_message],
    stream: false,
    tools: $tool_manifests
  }

  "INITIAL PAYLOAD" | print
  $payload | table --expand | print

  let initial_response = $payload | post-chat

  "INITIAL RESPONSE" | print
  $initial_response | table --expand | print

  if ($initial_response.message.content | is-not-empty) {
    $initial_response.message.content | print
    return
  }

  if ($initial_response.message.tool_calls | is-empty) {
    $initial_response | table --expand
    return
  }

  let tool_results = (
    $initial_response.message.tool_calls | each { call-tool $tools }
  )
  let new_context = [
    $initial_message
    {
      role: $initial_response.message.role
      content: $initial_response.message.content
      tool_calls: ($initial_response.message | get --optional tool_calls | default [])
    }
  ] | append $tool_results

  let new_payload = {
    model: "gemma4:e2b-32k",
    messages: $new_context,
    stream: false,
    tools: $tool_manifests
  }

  "NEW PAYLOAD" | print
  $new_payload | table --expand | print

  $new_payload | post-chat | get message.content | print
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
  let tool_result = $call.function.arguments | to json --raw | ^$tool.path
  let response = {
    role: "tool",
    content: $tool_result,
    tool_call_id: $call.id
  }
  $response
}
