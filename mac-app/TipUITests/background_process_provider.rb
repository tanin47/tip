#!/usr/bin/env ruby

# Leaves a background process behind that keeps stdout and stderr open after this script has exited.
# Tip must show the items without waiting for that process.

require 'json'

def main(input)
  Process.detach(spawn('/bin/sleep', '20'))

  puts [
    {
      type: 'text',
      value: "Background #{input}"
    }
  ].to_json
end

if __FILE__ == $0
  main(ARGV[0])
end
