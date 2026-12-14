/// Unit tests for TagFile properties and complex properties
module taglib.tag_file_tests;

version (unittest)
{
  import std.conv : to;
  import std.file : exists, mkdirRecurse, rmdirRecurse, tempDir, write;
  import std.path : buildPath;
  import std.process : thisProcessID;

  import taglib.id3v2_tests : mp3Data;
  import taglib.tag_file;
  import taglib.tag_variant;

  // Create a test MP3 file in a temporary directory and open it
  TagFile openTestFile(string dir, string name)
  {
    auto path = buildPath(dir, name);
    write(path, mp3Data);
    return new TagFile(path);
  }

  // Create a picture complex property entry
  ComplexEntry picture(string description, string type, ubyte[] data)
  {
    ComplexEntry entry;
    entry["data"] = TagVariant(data);
    entry["mimeType"] = TagVariant("image/png");
    entry["description"] = TagVariant(description);
    entry["pictureType"] = TagVariant(type);
    return entry;
  }

  // Run a test with a temporary directory
  void withTempDir(string name, void delegate(string dir) test)
  {
    auto dir = buildPath(tempDir, "taglib-d-" ~ name ~ "-" ~ thisProcessID.to!string);
    mkdirRecurse(dir);
    scope(exit) rmdirRecurse(dir);
    test(dir);
  }

  unittest // Using a file after it was closed
  {
    withTempDir("close", (dir) {
      auto tagFile = openTestFile(dir, "close.mp3");
      assert(tagFile.isOpen && tagFile.isValid);
      tagFile.title = "Title";
      assert(tagFile.title == "Title"); // Caches the tag pointer
      assert(tagFile.length >= 0);

      tagFile.close;
      assert(!tagFile.isOpen && !tagFile.isValid);

      // None of these may touch the freed file
      assert(tagFile.title is null && tagFile.year == 0 && tagFile.length == 0);
      assert(tagFile.prop("TITLE").length == 0 && tagFile.propKeys.length == 0);
      assert(tagFile.complexProp("PICTURE").length == 0 && tagFile.complexPropKeys.length == 0);
      assert(!tagFile.save && !tagFile.save(TagFileId3Ver.V3) && tagFile.id3Version == 0);
      tagFile.title = "Ignored";
      tagFile.setProp("ARTIST", "Ignored");
      assert(!tagFile.setComplexProp("PICTURE", [picture("a", "Other", [1])]));
      tagFile.close; // Closing twice is fine
    });
  }

  unittest // Basic tags and named properties
  {
    withTempDir("props", (dir) {
      auto tagFile = openTestFile(dir, "props.mp3");
      tagFile.title = "Title";
      tagFile.artist = "Artist";
      tagFile.year = 1999;
      tagFile.track = 4;
      tagFile.setProp("ALBUM", "Album");
      tagFile.setPropValues("GENRE", ["Rock", "Pop"]);
      assert(tagFile.save);
      tagFile.close;

      tagFile = new TagFile(buildPath(dir, "props.mp3"));
      assert(tagFile.title == "Title" && tagFile.artist == "Artist" && tagFile.year == 1999 && tagFile.track == 4);
      assert(tagFile.prop("ALBUM") == ["Album"]);
      assert(tagFile.prop("GENRE") == ["Rock", "Pop"]);
      assert(tagFile.propValues["ALBUM"] == ["Album"]);

      // Clearing
      tagFile.setProp("ALBUM", cast(string)null);
      assert(tagFile.prop("ALBUM").length == 0);
      tagFile.setPropValues("GENRE", []);
      assert(tagFile.prop("GENRE").length == 0);
      tagFile.setProp("ARTIST", "A");
      tagFile.appendProp("ARTIST", "B");
      assert(tagFile.prop("ARTIST") == ["A", "B"]);
      tagFile.appendProp("ARTIST", cast(string)null);
      assert(tagFile.prop("ARTIST").length == 0);
      tagFile.title = null; // Same as an empty string
      assert(tagFile.title == "");
      tagFile.close;
    });
  }

  unittest // Complex properties with several entries
  {
    withTempDir("complex", (dir) {
      auto tagFile = openTestFile(dir, "complex.mp3");
      assert(tagFile.setComplexProp("PICTURE", [picture("one", "Front Cover", [1, 2, 3]),
        picture("two", "Back Cover", [4, 5, 6, 7])]));
      assert(tagFile.save);
      tagFile.close;

      tagFile = new TagFile(buildPath(dir, "complex.mp3"));
      assert(tagFile.complexPropKeys == ["PICTURE"]);
      auto pictures = tagFile.complexProp("PICTURE");
      assert(pictures.length == 2); // Both entries, not just the last one
      assert(pictures[0]["description"].getString == "one" && pictures[0]["data"].getByteArray == [1, 2, 3]);
      assert(pictures[1]["description"].getString == "two" && pictures[1]["data"].getByteArray == [4, 5, 6, 7]);
      assert(tagFile.complexPropValues["PICTURE"].length == 2);

      assert(tagFile.appendComplexProp("PICTURE", picture("three", "Other", [8])));
      assert(tagFile.complexProp("PICTURE").length == 3);
      assert(!tagFile.appendComplexProp("PICTURE", ComplexEntry.init)); // Empty entries are rejected
      assert(tagFile.complexProp("PICTURE").length == 3);

      assert(tagFile.setComplexProp("PICTURE", [picture("only", "Other", [9])]));
      assert(tagFile.complexProp("PICTURE").length == 1);

      // String list values are passed to TagLib null terminated
      ComplexEntry entry;
      entry["data"] = TagVariant(["a", "bb", "ccc"]);
      entry["mimeType"] = TagVariant("image/png");
      assert(tagFile.setComplexProp("PICTURE", [entry]));

      assert(tagFile.clearComplexProp("PICTURE"));
      assert(tagFile.complexProp("PICTURE").length == 0);
      assert(!tagFile.clearComplexProp("NOSUCHPROPERTY")); // TagLib result is reported
      tagFile.close;
    });
  }

  unittest // Memory buffer files
  {
    auto tagFile = new TagFile(mp3Data);
    assert(tagFile.isOpen && tagFile.isValid);
    tagFile.setProp("TITLE", "In memory");
    assert(tagFile.save);
    tagFile.close;
    assert(!tagFile.isOpen);
  }
}
