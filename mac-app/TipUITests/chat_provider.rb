#!/usr/bin/env ruby

require 'json'

def emit(type, value)
  puts({type: type, value: value}.to_json)
  $stdout.flush
end

def main(args)
  if args[0] == '--chat'
    session_index = args.index('--chat-session')
    message_index = args.index('--chat-message')

    if message_index.nil?
      # The first turn: stream the reply in two parts.
      emit('session', 'session-1')
      emit('text', 'Revised ')
      sleep 0.3
      emit('text', args[1])
    elsif args[message_index + 1] == 'markdown'
      emit('text', <<~MARKDOWN)
        # Heading

        Some **bold** text and `code`.
        A second line.

        - First item
        - Second item

        1. One
        2. Two

        > A quote

        ```
        let x = 1
        ```

        | Name | Value |
        |------|-------|
        | a    | 1     |
      MARKDOWN
    elsif args[message_index + 1] == 'activity'
      emit('activity', 'Reading notes.txt')
      sleep 1.5
      emit('text', 'Done reading')
    elsif args[message_index + 1] == 'stream'
      # A long reply that streams for a few seconds.
      40.times do |i|
        emit('text', "Streamed line #{i + 1}\n\n")
        sleep 0.1
      end
    elsif args[message_index + 1] == 'fail'
      $stderr.puts 'Something broke'
      exit 1
    else
      emit('text', "Reply to #{args[message_index + 1]} in #{args[session_index + 1]}")
    end
    return
  end

  input = args[0]
  puts [
    {
      type: 'ai_chat',
      label: "Revise #{input}",
      value: "Please revise #{input}",
      args: ['--chat', input]
    }
  ].to_json
end

if __FILE__ == $0
  main(ARGV)
end
