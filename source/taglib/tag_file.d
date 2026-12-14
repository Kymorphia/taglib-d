module taglib.tag_file;

import std.string : fromStringz, toStringz;

import taglib.tag_c;
import taglib.tag_variant;

alias FileType = TagLib_File_Type; /// File type enum
alias ComplexEntry = TagVariant[string];

/// ID3 tag version to use when saving
enum TagFileId3Ver
{
  V3 = 3, /// ID3v2.3, understood by the widest range of players and devices
  V4 = 4, /// ID3v2.4, the TagLib default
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
   *   filename = The name of the file
   */
  this(string filename)
  {
    version(Windows)
    {
      import std.utf : toUTF16z;
      _file = taglib_file_new_wchar(filename.toUTF16z);
    }
    else
      _file = taglib_file_new(filename.toStringz);
  }

  /**
   * Create a TagFile from a filename. Rather than trying to guess the type it will use the one specified.
   * Params:
   *   filename = The name of the file
   *   type = The file type to use
   */
  this(string filename, FileType type)
  {
    version(Windows)
    {
      import std.utf : toUTF16z;
      _file = taglib_file_new_wchar(filename.toUTF16z, type);
    }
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

  version (Windows)
  {
    import core.stdc.wchar_ : wchar_t;

    /**
    * Create a TagFile from a filename. The file type will be guessed by TagLib.
    * Params:
    *   filename = The name of the file
    */
    this(wchar_t[] filename)
    {
      _file = taglib_file_new(filename.toStringz);
    }

    /**
    * Create a TagFile from a filename. Rather than trying to guess the type it will use the one specified.
    * Params:
    *   filename = The name of the file
    *   type = The file type to use
    */
    this(string filename, FileType type)
    {
      _file = taglib_file_new_type(filename.toStringz, type);
    }

    /**
    * Creates a TagLib file based on filename (Windows wchar_t).  TagLib will try to guess the file
    * type.
    *
    * Returns: null if the file type cannot be determined or the file cannot
    * be opened.
    */
    extern(C) TagLib_File* taglib_file_new_wchar(const(wchar_t)* filename);


    /**
    * Creates a TagLib file based on filename (Windows wchar_t).  Rather than attempting to guess
    * the type, it will use the one specified by type.
    */
    extern(C) TagLib_File* taglib_file_new_type_wchar(const(wchar_t)* filename, TagLib_File_Type type);
  }

  ~this()
  {
    close;
  }

  /**
   * Is file open?
   * Returns: true if file is open, false otherwise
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
   *   val = The title
   */
  @property void title(string val)
  {
    if (tag)
      taglib_tag_set_title(tag, val.toStringz);
  }

  /**
   * Set artist tag.
   * Params:
   *   val = The artist
   */
  @property void artist(string val)
  {
    if (tag)
      taglib_tag_set_artist(tag, val.toStringz);
  }

  /**
   * Set album tag.
   * Params:
   *   val = The album
   */
  @property void album(string val)
  {
    if (tag)
      taglib_tag_set_album(tag, val.toStringz);
  }

  /**
   * Set comment tag.
   * Params:
   *   val = The comment
   */
  @property void comment(string val)
  {
    if (tag)
      taglib_tag_set_comment(tag, val.toStringz);
  }

  /**
   * Set genre tag.
   * Params:
   *   val = The genre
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
   * Returns: Array of values for the property (can be empty)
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
   * Set complex properties.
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

    auto attrs = new TagLib_Complex_Property_Attribute[entry.length];
    auto attrPtrs = new TagLib_Complex_Property_Attribute*[](entry.length + 1);
    size_t i;

    foreach (key, val; entry)
    {
      attrs[i].key = cast(char*)key.toStringz;
      attrs[i].value = val.cVariant;
      attrPtrs[i] = &attrs[i];
      i++;
    }

    return taglib_complex_property_set_append(_file, name.toStringz, attrPtrs.ptr);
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
   * Saves the file to disk. ID3 tags (MP3, WAV, AIFF, etc) are written as ID3v2.4. Use save(TagFileId3Ver) to write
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
   * Params:
   *   id3Ver = ID3 tag version to write
   * Returns: true on success, false otherwise
   */
  bool save(TagFileId3Ver id3Ver)
  {
    return _file ? taglib_file_save_id3v2(_file, id3Ver) : false;
  }

  /**
   * Get the version of the ID3v2 tag stored in the file. Read it before changing tags, so that a file can be saved
   * with the same version it was loaded with, since a newly created ID3v2 tag is version 4.
   * Returns: 3 or 4, or 0 if the file has no ID3v2 tag, its format does not use them, or it is not open
   */
  @property uint id3Version()
  {
    return _file ? taglib_file_id3v2_version(_file) : 0;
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
