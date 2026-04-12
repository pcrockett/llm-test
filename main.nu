#!/usr/bin/env nu

use tools/get_current_weather

const ME = path self
const TOOLS = [
  get_current_weather
]
let THIS_DIR = $ME | path dirname
let TOOLS_DIR = $THIS_DIR | path join tools

def main [prompt: string]: nothing -> nothing {
  let tool_manifests = (
    $TOOLS
    | each {|tool|
      $TOOLS_DIR | path join $tool manifest.json | open
    }
  )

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
    $initial_response.message.tool_calls | each { call-tool }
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

def call-tool []: record -> record {
  let $call = $in
  let result = match ($call.function.name) {
    get_current_weather => { get_current_weather $call.function.arguments }
    $x => { error make {msg: $"LLM tried to call tool `($x)` but no tool exists with that name."} }
  }
  let response = {
    role: "tool",
    content: $result,
    tool_call_id: $call.id
  }
  $response
}
