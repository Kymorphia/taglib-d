module taglib.tag_file;

import std.string : fromStringz, toStringz;

version (Windows)
  import std.utf : toUTF16z;

import taglib.tag_c;
import taglib.tag_variant;

alias FileType = TagLib_File_Type; /// File type enum
/// One entry of a complex property, a map of attribute names to TagVariant values (a picture has several)
alias ComplexEntry = TagVariant[string];

/// ID3 tag version
enum Id3v2Ver
{
  None = 0, /// No ID3v2 tag (saving uses the default ID3v2.4)
  V2 = 2, /// ID3v2.2, read only (saving upgrades it to ID3v2.3)
  V3 = 3, /// ID3v2.3, understood by the widest range of players and devices
  V4 = 4, /// ID3v2.4, the TagLib default
}

/// Types of tags which a file can contain, used as flags by TagFile.tagTypes()
enum TagTypes : uint
{
  None = 0, /// No tags
  Id3v1 = 1 << 0, /// ID3v1 tag
  Id3v2 = 1 << 1, /// ID3v2 tag
  Ape = 1 << 2, /// APE tag
  XiphComment = 1 << 3, /// Xiph comment (Vorbis comment), used by FLAC and the Ogg formats
  Mp4 = 1 << 4, /// MP4 tag (iTunes style metadata)
  Asf = 1 << 5, /// ASF tag (Windows Media)
  Info = 1 << 6, /// RIFF INFO tag, used by WAV files
  DsdiffDiin = 1 << 7, /// DSDIFF edited master information (DIIN) tag
  Mod = 1 << 8, /// Module tag (title and comment of MOD, IT, S3M and XM files)
}

shared static this()
{
  taglib_set_string_management_enabled(false);
}

/// TagFile class
class TagFile
{
  /**
   * Create a TagFile from a filename. The file type will be guessed by TagLib.
   * Params:
   *   filename = The name of the file (UTF-8, it is converted to UTF-16 on Windows)
   */
  this(string filename)
  {
    version (Windows)
      _file = taglib_file_new_wchar(filename.toUTF16z);
    else
      _file = taglib_file_new(filename.toStringz);
  }

  /**
   * Create a TagFile from a filename. Rather than trying to guess the type it will use the one specified.
   * Params:
   *   filename = The name of the file (UTF-8, it is converted to UTF-16 on Windows)
   *   type = The file type to use
   */
  this(string filename, FileType type)
  {
    version (Windows)
      _file = taglib_file_new_type_wchar(filename.toUTF16z, type);
    else
      _file = taglib_file_new_type(filename.toStringz, type);
  }

  /**
   * Create a TagFile object from data in memory.
   * Params:
   *   data = The data to use for the file
   */
  this(ubyte[] data)
  {
    _ioStream = taglib_memory_iostream_new(cast(char*)data.ptr, cast(uint)data.length);
    _file = taglib_file_new_iostream(_ioStream);
  }

  ~this()
  {
    close;
  }

  /**
   * Has the file been opened and not closed yet? This is still true if TagLib could not read the file, use
   * isValid() to check for that.
   * Returns: true until close() is called, false otherwise
   */
  bool isOpen() const
  {
    return _file !is null;
  }

  /**
   * Is file open, readable, and valid information for the Tag/AudioProperties was found.
   * Returns: true if valid, false otherwise
   */
  bool isValid() const
  {
    return _file && taglib_file_is_valid(_file);
  }

  /**
   * Close the tag file and free the associated resources. No other methods should be called after this.
   */
  void close()
  {
    if (_file)
    {
      taglib_file_free(_file);
      _file = null;
    }

    if (_ioStream)
    {
      taglib_iostream_free(_ioStream);
      _ioStream = null;
    }

    _tag = null;
    _audioProps = null;
  }

  /**
   * Get title tag.
   * Returns: The title
   */
  @property string title()
  {
    if (!tag)
      return null;

    auto cstr = taglib_tag_title(tag);
    scope(exit) taglib_free(cstr);
    return cstr.fromStringz.idup;
  }

  /**
   * Get artist tag.
   * Returns: The artist
   */
  @property string artist()
  {
    if (!tag)
      return null;

    auto cstr = taglib_tag_artist(tag);
    scope(exit) taglib_free(cstr);
    return cstr.fromStringz.idup;
  }

  /**
   * Get album tag.
   * Returns: The album
   */
  @property string album()
  {
    if (!tag)
      return null;

    auto cstr = taglib_tag_album(tag);
    scope(exit) taglib_free(cstr);
    return cstr.fromStringz.idup;
  }

  /**
   * Get comment tag.
   * Returns: The comment
   */
  @property string comment()
  {
    if (!tag)
      return null;

    auto cstr = taglib_tag_comment(tag);
    scope(exit) taglib_free(cstr);
    return cstr.fromStringz.idup;
  }

  /**
   * Get genre tag.
   * Returns: The genre
   */
  @property string genre()
  {
    if (!tag)
      return null;

    auto cstr = taglib_tag_genre(tag);
    scope(exit) taglib_free(cstr);
    return cstr.fromStringz.idup;
  }

  /**
   * Get year tag.
   * Returns: The year
   */
  @property uint year()
  {
    return tag ? taglib_tag_year(tag) : 0;
  }

  /**
   * Get track tag.
   * Returns: The track
   */
  @property uint track()
  {
    return tag ? taglib_tag_track(tag) : 0;
  }

  /**
   * Get the length of the file in seconds.
   */
  @property int length()
  {
    return audioProps ? taglib_audioproperties_length(audioProps) : 0;
  }

  /**
   * Get the bitrate of the file in kb/s.
   */
  @property int bitRate()
  {
    return audioProps ? taglib_audioproperties_bitrate(audioProps) : 0;
  }

  /**
   * Get the sample rate of the file in Hz.
   */
  @property int sampleRate()
  {
    return audioProps ? taglib_audioproperties_samplerate(audioProps) : 0;
  }

  /**
   * Get the number of channels of the file.
   */
  @property int channels()
  {
    return audioProps ? taglib_audioproperties_channels(audioProps) : 0;
  }

  /**
   * Set title tag.
   * Params:
   *   val = The title (null is the same as an empty string, which clears it)
   */
  @property void title(string val)
  {
    if (tag)
      taglib_tag_set_title(tag, val.toStringz);
  }

  /**
   * Set artist tag.
   * Params:
   *   val = The artist (null is the same as an empty string, which clears it)
   */
  @property void artist(string val)
  {
    if (tag)
      taglib_tag_set_artist(tag, val.toStringz);
  }

  /**
   * Set album tag.
   * Params:
   *   val = The album (null is the same as an empty string, which clears it)
   */
  @property void album(string val)
  {
    if (tag)
      taglib_tag_set_album(tag, val.toStringz);
  }

  /**
   * Set comment tag.
   * Params:
   *   val = The comment (null is the same as an empty string, which clears it)
   */
  @property void comment(string val)
  {
    if (tag)
      taglib_tag_set_comment(tag, val.toStringz);
  }

  /**
   * Set genre tag.
   * Params:
   *   val = The genre (null is the same as an empty string, which clears it)
   */
  @property void genre(string val)
  {
    if (tag)
      taglib_tag_set_genre(tag, val.toStringz);
  }

  /**
   * Set year tag.
   * Params:
   *   val = The year
   */
  @property void year(uint val)
  {
    if (tag)
      taglib_tag_set_year(tag, val);
  }

  /**
   * Set track tag.
   * Params:
   *   val = The track
   */
  @property void track(uint val)
  {
    if (tag)
      taglib_tag_set_track(tag, val);
  }

  /**
   * Get property keys for a TagFile.
   * Returns: Array of property keys
   */
  string[] propKeys()
  {
    if (!_file)
      return [];

    auto cKeys = taglib_property_keys(_file);
    string[] keys;

    if (!cKeys)
      return keys;

    scope(exit) taglib_property_free(cKeys);

    for (auto i = 0; cKeys[i]; i++)
      keys ~= cKeys[i].fromStringz.idup;

    return keys;
  }

  /**
   * Get values for a property.
   * Params:
   *   name = Name of the property
   * Returns: Array of values for the property (empty if the property does not exist)
   */
  string[] prop(string name)
  {
    if (!_file)
      return [];

    auto cVals = taglib_property_get(_file, name.toStringz);
    string[] vals;

    if (!cVals)
      return vals;

    scope(exit) taglib_property_free(cVals);

    for (auto i = 0; cVals[i]; i++)
      vals ~= cVals[i].fromStringz.idup;

    return vals;
  }

  /**
   * A convenience method to get all properties and their values.
   * Returns: A map keyed by property name with an array of string values for each property
   */
  string[][string] propValues()
  {
    string[][string] propVals;

    foreach(k; propKeys)
      propVals[k] = prop(k);

    return propVals;
  }

  /**
   * Set a property or clear it.
   * Params:
   *   name = Name of property
   *   value = Value of property (null to clear it)
   */
  void setProp(string name, string value)
  {
    if (_file)
      taglib_property_set(_file, name.toStringz, value is null ? null : value.toStringz);
  }

  /**
   * Set a property or clear it. Allows for multiple values to be assigned.
   * Params:
   *   name = Name of property
   *   values = Array of values to assign (empty to clear it)
   */
  void setPropValues(string name, const(string)[] values)
  {
    if (_file)
    {
      setProp(name, cast(string)null);

      foreach (v; values)
        appendProp(name, v);
    }
  }

  /**
   * Append a value to a property or clear it.
   * Params:
   *   name = Name of property
   *   value = Value to append to property (null to clear it)
   */
  void appendProp(string name, string value)
  {
    if (_file)
      taglib_property_set_append(_file, name.toStringz, value is null ? null : value.toStringz);
  }

  /**
   * Get complex property keys for a TagFile.
   * Returns: Array of complex property keys
   */
  string[] complexPropKeys()
  {
    if (!_file)
      return [];

    auto cKeys = taglib_complex_property_keys(_file);
    string[] keys;

    if (!cKeys)
      return keys;

    scope(exit) taglib_complex_property_free_keys(cKeys);

    for (auto i = 0; cKeys[i]; i++)
      keys ~= cKeys[i].fromStringz.idup;

    return keys;
  }

  /**
   * Get a complex property value.
   * Params:
   *   name = Name of property to get
   * Returns: Array of complex entries for the complex property or an empty array
   */
  ComplexEntry[] complexProp(string name)
  {
    ComplexEntry[] propEntries;

    if (!_file)
      return propEntries;

    TagLib_Complex_Property_Attribute*** maps = taglib_complex_property_get(_file, name.toStringz);

    if (!maps)
      return propEntries;

    scope(exit) taglib_complex_property_free(maps);

    for (auto i = 0; maps[i]; i++)
    {
      auto attribs = maps[i];
      ComplexEntry entry;

      for (auto i2 = 0; attribs[i2]; i2++)
      {
        auto attr = attribs[i2];
        auto keyName = attr.key.fromStringz.idup;
        entry[keyName] = TagVariant(attr.value);
      }

      propEntries ~= entry;
    }

    return propEntries;
  }

  /**
   * A convenience method to get all complex properties and their values.
   * Returns: A map keyed by the property name with an array of ComplexEntry as the values
   */
  ComplexEntry[][string] complexPropValues()
  {
    ComplexEntry[][string] propVals;

    foreach(k; complexPropKeys)
      propVals[k] = complexProp(k);

    return propVals;
  }

  /**
   * Set a complex property, replacing all of its entries. Entries are added one at a time, so if adding one fails the
   * entries before it stay in the file.
   * Params:
   *   name = Key name of complex property to assign
   *   entries = Array of complex entries for the property (empty to clear)
   * Returns: true on success, false otherwise
   */
  bool setComplexProp(string name, ComplexEntry[] entries)
  {
    if (!_file)
      return false;

    if (!taglib_complex_property_set(_file, name.toStringz, null))
      return false;

    if (entries.length == 0)
      return true;

    foreach (entry; entries)
      if (!appendComplexProp(name, entry))
        return false;

    return true;
  }

  /**
   * Append complex property values.
   * Params:
   *   name = Key name of complex property to append to
   *   entry = Append an entry to a complex property
   * Returns: true on success, false otherwise
   */
  bool appendComplexProp(string name, ComplexEntry entry)
  {
    if (!_file || entry.length == 0)
      return false;

    auto attribs = toCAttributes(entry); // GC memory, only used during the call (see toCAttributes)

    return taglib_complex_property_set_append(_file, name.toStringz, attribs);
  }

  /**
   * Clear a complex property.
   * Params:
   *   name = Key name of complex property to clear
   * Returns: true on success, false otherwise
   */
  bool clearComplexProp(string name)
  {
    return setComplexProp(name, []);
  }

  /**
   * Saves the file to disk. ID3 tags (MP3, WAV, AIFF, etc) are written as ID3v2.4. Use save(Id3v2Ver) to write
   * ID3v2.3 tags instead.
   * Returns: true on success, false otherwise
   */
  bool save()
  {
    return _file ? taglib_file_save(_file) : false;
  }

  /**
   * Saves the file to disk using the specified ID3 tag version. This applies to the formats which use ID3v2 tags
   * (MP3, WAV, AIFF, DSF and DSDIFF), the version is ignored for other formats.
   *
   * ID3v2.3 has a few limits compared to ID3v2.4. Multiple values for a field (such as several artists) are stored
   * separated by a null character and not all players show them, the time of day in a date is not saved, and some
   * v2.4 only information is dropped.
   *
   * Specifying Id3v2Ver.V2 or Id3v2Ver.V3 will use Id3v2Ver.V3.
   * Any other value will use Id3v2Ver.V4.
   *
   * Params:
   *   id3Ver = ID3 tag version to write
   * Returns: true on success, false otherwise
   */
  bool save(Id3v2Ver id3Ver)
  {
    if (!_file) return false;
    id3Ver = (id3Ver == Id3v2Ver.V2 || id3Ver == Id3v2Ver.V3) ? Id3v2Ver.V3 : Id3v2Ver.V4;
    return taglib_file_save_id3v2(_file, id3Ver);
  }

  /**
   * Get the version of the ID3v2 tag stored in the file. Read it before changing tags, so that a file can be saved
   * with the same version it was loaded with, since a newly created ID3v2 tag is version 4.
   * Returns: The ID3 tag version or Id3v2Ver.None if file does not have an ID3 v2 tag or file is not open
   */
  @property Id3v2Ver id3Version()
  {
    return _file ? cast(Id3v2Ver)taglib_file_id3v2_version(_file) : Id3v2Ver.None;
  }

  /**
   * Get the type of the file, such as FileType.MPEG for MP3 files or FileType.FLAC for FLAC files.
   * Returns: The file type, or cast(FileType) -1 if the type is not known, the file could not be read, or it is not open
   */
  @property FileType fileType()
  {
    return _file ? cast(FileType) taglib_file_type(_file) : cast(FileType) -1;
  }

  /**
   * Get the types of the tags stored in the file, as a combination of TagTypes flags. For example an MP3 file with an
   * ID3v2 and an ID3v1 tag returns TagTypes.Id3v2 | TagTypes.Id3v1. Formats whose tag is always present (MP4, ASF and
   * the Ogg formats) only report it when it is not empty. Read it before changing tags if the stored state matters.
   * Returns: The tag type flags, or TagTypes.None if the file has no tags, could not be read, or is not open
   */
  @property TagTypes tagTypes()
  {
    return _file ? cast(TagTypes) taglib_file_tag_types(_file) : TagTypes.None;
  }

  /**
   * Get the Tag associated with a File object.
   *
   * NOTE: Most users will not need to use this, since there are other more convenient individual properties.
   *
   * Returns: The Tag or null if tag file not open
   */
  private TagLib_Tag* tag()
  {
    if (!_tag && _file)
      _tag = taglib_file_tag(_file); // Gets freed when _file does

    return _tag;
  }

  /**
   * Get audio properties structure for a file.
   *
   * NOTE: Most users will not need to use this, since there are other more convenient individual properties.
   *
   * Returns: Audio properties structure pointer or null if tag file not open
   */
  private const(TagLib_AudioProperties)* audioProps()
  {
    if (!_audioProps && _file)
      _audioProps = taglib_file_audioproperties(_file); // Gets freed when _file does

    return _audioProps;
  }

private:
  TagLib_File* _file;
  TagLib_IOStream* _ioStream;
  TagLib_Tag *_tag;
  const(TagLib_AudioProperties)* _audioProps;
}
