#!/usr/bin/env ruby

# Prints far more than a pipe holds (about 64 KB), so it only finishes if Tip reads the output while it runs.

require 'json'

def main(input)
  puts [
    {
      type: 'text',
      label: "Large #{input}",
      value: 'x' * 300_000
    }
  ].to_json
end

if __FILE__ == $0
  main(ARGV[0])
end
