/// Unit tests for saving ID3v2.3 and ID3v2.4 tags
module taglib.id3v2_tests;

version (unittest)
{
  import std.file : mkdirRecurse, read, rmdirRecurse, tempDir, write;
  import std.path : buildPath;
  import std.process : thisProcessID;
  import std.conv : to;

  import taglib.tag_file;

  // Minimal MPEG audio file: a few silent MPEG 1 Layer 3 frames (128 kbps, 44.1 kHz, 417 bytes each)
  ubyte[] mp3Data()
  {
    ubyte[] data;

    foreach (i; 0 .. 4)
    {
      auto frame = new ubyte[417];
      frame[0 .. 4] = [0xFF, 0xFB, 0x90, 0x64];
      data ~= frame;
    }

    return data;
  }

  // Big endian 32 bit value
  ubyte[] be32(uint val)
  {
    return [cast(ubyte)(val >> 24), cast(ubyte)(val >> 16), cast(ubyte)(val >> 8), cast(ubyte)val];
  }

  // Little endian 32 bit value
  ubyte[] le32(uint val)
  {
    return [cast(ubyte)val, cast(ubyte)(val >> 8), cast(ubyte)(val >> 16), cast(ubyte)(val >> 24)];
  }

  // Minimal WAV file: 16 bit mono PCM at 8 kHz with 100 samples of silence
  ubyte[] wavData()
  {
    auto samples = new ubyte[200];
    auto fmt = cast(ubyte[])[1, 0, 1, 0] ~ le32(8000) ~ le32(16000) ~ cast(ubyte[])[2, 0, 16, 0];
    auto body_ = cast(ubyte[])"WAVE" ~ cast(ubyte[])"fmt " ~ le32(16) ~ fmt ~ cast(ubyte[])"data" ~ le32(200) ~ samples;
    return cast(ubyte[])"RIFF" ~ le32(cast(uint)body_.length) ~ body_;
  }

  // Minimal AIFF file: 16 bit mono PCM at 44.1 kHz with 100 samples of silence
  ubyte[] aiffData()
  {
    auto comm = cast(ubyte[])[0, 1] ~ be32(100) ~ cast(ubyte[])[0, 16] ~ cast(ubyte[])[0x40, 0x0E, 0xAC, 0x44, 0, 0, 0, 0, 0, 0];
    auto ssnd = be32(0) ~ be32(0) ~ new ubyte[200];
    auto body_ = cast(ubyte[])"AIFF" ~ cast(ubyte[])"COMM" ~ be32(cast(uint)comm.length) ~ comm
      ~ cast(ubyte[])"SSND" ~ be32(cast(uint)ssnd.length) ~ ssnd;
    return cast(ubyte[])"FORM" ~ be32(cast(uint)body_.length) ~ body_;
  }

  // Find the major version of the first ID3v2 header in file data (0 if none)
  uint id3HeaderVersion(const(ubyte)[] data)
  {
    foreach (i; 0 .. data.length - 5)
      if (data[i .. i + 3] == cast(ubyte[])"ID3" && (data[i + 3] == 3 || data[i + 3] == 4) && data[i + 4] == 0)
        return data[i + 3];

    return 0;
  }

  // Write a test file, set a title and save it using the specified function, returns the ID3v2 version found in the file
  uint saveTestFile(string dir, string name, ubyte[] data, bool delegate(TagFile) saveFunc)
  {
    auto path = buildPath(dir, name);
    write(path, data);

    auto tagFile = new TagFile(path);
    scope(exit) tagFile.close;

    assert(tagFile.isValid, "Test file " ~ name ~ " is not valid");
    tagFile.setProp("TITLE", "Test Title");
    assert(saveFunc(tagFile), "Save of " ~ name ~ " failed");
    tagFile.close;

    auto reread = new TagFile(path);
    scope(exit) reread.close;
    assert(reread.getProp("TITLE") == ["Test Title"], "Title of " ~ name ~ " was not saved");

    return id3HeaderVersion(cast(const(ubyte)[])read(path));
  }

  unittest // Saving ID3v2.3 and ID3v2.4 tags
  {
    auto dir = buildPath(tempDir, "taglib-d-id3v2-test-" ~ thisProcessID.to!string);
    mkdirRecurse(dir);
    scope(exit) rmdirRecurse(dir);

    ubyte[][string] formats = ["mp3": mp3Data, "wav": wavData, "aiff": aiffData];

    foreach (ext, data; formats)
    {
      assert(saveTestFile(dir, "plain." ~ ext, data, (f) => f.save) == 4, "Plain save of " ~ ext ~ " should be v2.4");
      assert(saveTestFile(dir, "v3." ~ ext, data, (f) => f.save(TagFileId3Ver.V3)) == 3, ext ~ " should be saved as v2.3");
      assert(saveTestFile(dir, "v4." ~ ext, data, (f) => f.save(TagFileId3Ver.V4)) == 4, ext ~ " should be saved as v2.4");
    }
  }

  unittest // Reading the ID3v2 version of a file
  {
    auto dir = buildPath(tempDir, "taglib-d-id3v2-version-test-" ~ thisProcessID.to!string);
    mkdirRecurse(dir);
    scope(exit) rmdirRecurse(dir);

    auto path = buildPath(dir, "version.mp3");
    write(path, mp3Data);

    auto tagFile = new TagFile(path);
    assert(tagFile.isValid);
    assert(tagFile.id3Version == 0, "A file with no ID3v2 tag should report version 0");
    tagFile.setProp("TITLE", "Title");
    assert(tagFile.save(TagFileId3Ver.V3));
    tagFile.close;
    assert(tagFile.id3Version == 0, "A closed file should report version 0");

    tagFile = new TagFile(path);
    assert(tagFile.id3Version == 3);
    tagFile.setProp("TITLE", "Title 2");
    assert(tagFile.save(cast(TagFileId3Ver)tagFile.id3Version)); // Preserve the existing version
    tagFile.close;

    tagFile = new TagFile(path);
    assert(tagFile.id3Version == 3, "Saving with the existing version should keep it");
    assert(tagFile.save(TagFileId3Ver.V4));
    tagFile.close;

    tagFile = new TagFile(path);
    assert(tagFile.id3Version == 4);
    tagFile.close;
  }
}
