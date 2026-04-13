example:

```bash
./main.nu "What is the average temperature across Berlin, Munich, Hamburg, Frankfurt?
**DO NOT** perform any math on your own. Instead use the 'reduce' tool for all math."
```

generates output something like this:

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
