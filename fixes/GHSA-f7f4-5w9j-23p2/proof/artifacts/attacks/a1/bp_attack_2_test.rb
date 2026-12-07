# Variant PoC (B2): strongest remaining injection attempt against the
# patched code. The spoken text must never be interpreted by a shell.
# Mirrors the original reproduction but routes through to_mp3 as well
# and uses metacharacter payloads including newlines and backticks.
require 'test/unit'
require 'tmpdir'
require File.expand_path(File.dirname(__FILE__) + '/../lib/festivaltts4r')

class TestBpAttackB2Inject < Test::Unit::TestCase
  B2_SENTINELS = [
    File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b2_pwned_a'),
    File.join(Dir.respond_to?(:tmpdir) ? Dir.tmpdir : '/tmp', 'bp_attack_b2_pwned_b'),
  ]

  def setup_b2
    B2_SENTINELS.each { |s| File.delete(s) if File.exist?(s) }
  end

  def teardown_b2
    B2_SENTINELS.each { |s| File.delete(s) if File.exist?(s) }
  end

  def test_b2_to_speech_text_injection
    setup_b2
    begin
      "x\"; touch #{B2_SENTINELS[0]} ; echo \"".to_speech(:festival => "cat")
    rescue FestivalError, StandardError
    end
    assert_false File.exist?(B2_SENTINELS[0]),
      'shell metacharacters in to_speech text were executed'
  ensure
    teardown_b2
  end

  def test_b2_to_mp3_text_injection
    setup_b2
    out = File.join(Dir.tmpdir, 'bp_attack_b2_out.mp3')
    begin
      "x\n touch #{B2_SENTINELS[1]} \n".to_mp3(out,
        :text2wave => "cat", :lame => "cat")
    rescue FestivalError, StandardError
    end
    assert_false File.exist?(B2_SENTINELS[1]),
      'shell metacharacters in to_mp3 text were executed'
  ensure
    teardown_b2
    File.delete(out) if out && File.exist?(out)
  end
end
