# Test to verify that the patch prevents command injection in to_speech method
require 'test/unit'
require 'tmpdir'

# Load the library
begin
  require File.dirname(__FILE__) + '/../lib/festivaltts4r'
rescue LoadError
  # If the gem is not installed, try loading from lib
  $LOAD_PATH.unshift File.join(File.dirname(__FILE__), '..', 'lib')
  require 'festivaltts4r'
end

class TestBpAttackB1CommandInjection < Test::Unit::TestCase

  def test_bp_attack_b1_shell_injection_prevented
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b1_sentinel')
    File.delete(sentinel) if File.exist?(sentinel)

    # Payload that would trigger command injection if shell was used
    payload = '"; touch ' + sentinel + '; echo "'

    begin
      # This should not execute the injected command
      payload.to_speech
    rescue FestivalError, StandardError
      # Expected behavior - the patched code should either work correctly 
      # or raise an error, but not allow command execution
    end

    # Verify that the sentinel file was NOT created (command injection prevented)
    assert_false File.exist?(sentinel),
      "Shell metacharacters in the spoken text were executed as commands - patch failed!"
  ensure
    File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end

  # Helper method since assert_false might not be available in all test/unit versions
  def assert_false(condition, message = nil)
    assert !condition, message
  end
end
