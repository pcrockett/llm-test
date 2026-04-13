# llm-test

an agentic AI demo that works with even the wimpiest of self-hosted models. written
in Nushell in a little more than 100 lines of code, with no dependencies (besides the
Ollama REST API).

oh, and of course the code is 100% artisinally hand-crafted.

## tools

it's easy to create your own tools which the AI can call. just add an executable file to
the `tools` directory. requirements for the executable:

- the tool should parse arguments from stdin as JSON
- when the tool is finished, it should write results to stdout (JSON optional)
- executing your tool with a single parameter `discover` should cause your tool to
  output JSON metadata about the tool (including its description and expected inputs)

tools can be written in any language, and it doesn't matter if it's a scripting language
or a compiled executable.

## example

i've written two tool scripts in Nushell: `get_current_weather` and `reduce`. now i can
prompt the AI with a stupid useless question:

```bash
./main.nu "What is the average temperature across Berlin, Munich, Hamburg, Frankfurt?
**DO NOT** perform any math on your own. Instead use the 'reduce' tool for all math."
```

that should generate output something like this:

```plaintext
Processing...
Calling `get_current_weather` with arguments:
{
  "location": "Berlin"
}
Calling `get_current_weather` with arguments:
{
  "location": "Munich"
}
Calling `get_current_weather` with arguments:
{
  "location": "Hamburg"
}
Calling `get_current_weather` with arguments:
{
  "location": "Frankfurt"
}
Processing...
Calling `reduce` with arguments:
{
  "input": [
    14,
    9,
    9,
    10
  ],
  "op": "+"
}
Processing...
Calling `reduce` with arguments:
{
  "input": [
    42,
    4
  ],
  "op": "/"
}
Processing...
The average temperature across Berlin, Munich, Hamburg, and Frankfurt is 10.5°C.
```
