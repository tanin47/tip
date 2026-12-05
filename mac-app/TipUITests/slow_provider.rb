#!/usr/bin/env ruby

# Takes longer than the time limit the test sets, so Tip must give up on it.

require 'json'

def main(input)
  sleep 8

  puts [
    {
      type: 'text',
      value: "Slow #{input}"
    }
  ].to_json
end

if __FILE__ == $0
  main(ARGV[0])
end
