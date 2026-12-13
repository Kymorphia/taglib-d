/// Display named properties of TagLib supported media files
module named_props;

import std.array : array;
import std.algorithm : canFind, endsWith, map, max, reduce, sort;
import std.conv : to;
import std.file : dirEntries, isDir, SpanMode;
import std.format : format;
import std.stdio : writeln;
import std.string : join, toLower;
import taglib;

immutable string[] defaultExtensions = [
  "aac", "aif", "aiff", "ape", "flac", "m4a", "mp3", "ogg", "opus", "wav", "wma",
];

void main(string[] args)
{
  if (args.length < 2)
  {
    writeln("Usage: ", args[0], " FILES");
    return;
  }

  // Loop over the filenames
  foreach (name; args[1 .. $])
  {
    if (isDir(name))
    {
      foreach (string filename; dirEntries(name, SpanMode.breadth))
      {
        auto lowerName = filename.toLower;

        if (defaultExtensions.canFind!(x => lowerName.endsWith(x)))
          printProps(filename);
      }
    }
    else
      printProps(name);
  }
}

void printProps(string filename)
{
  auto tagFile = new TagFile(filename);

  if (!tagFile.isValid)
  {
    writeln("File '", filename, "' is not a valid TagLib file");
    return;
  }

  writeln("Named properties for file '", filename, "'");

  auto propValues = tagFile.getPropValues;
  auto maxKeyLength = reduce!(max)(0L, propValues.keys.map!(x => x.length)); // Get maximum width of all key names

  propValues.keys.array.sort // Sort the named property keys
    .map!(key => format("%-*s: %s\n", maxKeyLength, key, propValues[key].length == 1
    ? propValues[key][0] : propValues[key].to!string)) // Format the key names to lines with the key name and value (use single string values if only 1 value in array)
    .join // Join the lines
    .writeln; // Display them
}
