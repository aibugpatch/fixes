# Demonstrates that the patch fixes the original vulnerability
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

class TestBpAttackB4OriginalVulnerability < Test::Unit::TestCase

  def test_bp_attack_b4_original_vulnerability_fixed
    # This test demonstrates that the original vulnerability described in the advisory
    # has been fixed by the patch
    
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b4_exploit')
    File.delete(sentinel) if File.exist?(sentinel)
    
    # Original payload from CVE/Advisory that would have exploited the vulnerability
    # before the patch was applied
    original_payload = '"; touch ' + sentinel + '; echo "'
    
    # Before patch: this would have executed shell metacharacters
    # After patch: this should be handled safely without command execution
    
    begin
      # Try various methods that were vulnerable
      original_payload.to_speech
      original_payload.to_speech(:text => original_payload)
      
      # Also test with language parameter which had specific issues
      original_payload.to_speech(:language => 'english')
    rescue FestivalError, StandardError
      # This is expected behavior after patching - errors are better than exploits
    end
    
    # Critical assertion: the sentinel file must NOT exist
    # If it exists, the patch failed to prevent command injection
    assert_false File.exist?(sentinel),
      "Original vulnerability still exploitable: shell metacharacters executed as commands"
      
    # Clean up
    ensure
      File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end
  
  def test_bp_attack_b4_mp3_method_also_protected
    # Test that to_mp3 method is also protected against the same vulnerability
    sentinel = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b4_mp3_exploit')
    File.delete(sentinel) if File.exist?(sentinel)
    
    # Payload that would exploit to_mp3 if it were vulnerable
    payload = '"; touch ' + sentinel + '; echo "'
    test_file = File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b4_test.mp3')
    
    begin
      # This should not execute any shell commands
      payload.to_mp3(test_file)
    rescue FestivalError, StandardError
      # Expected - patched code prevents exploitation
    end
    
    # Verify exploit didn't work
    assert_false File.exist?(sentinel),
      "to_mp3 method still vulnerable to command injection"
      
    # Cleanup
    File.delete(test_file) if File.exist?(test_file)
    ensure
      File.delete(sentinel) if sentinel && File.exist?(sentinel)
  end
  
  # Helper method since assert_false might not be available in all test/unit versions
  def assert_false(condition, message = nil)
    assert !condition, message
  end
end
