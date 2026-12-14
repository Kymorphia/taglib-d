/**
 * TagVariant, the value type used by TagLib complex properties.
 *
 * A TagVariant owns its value as a regular D value (string, string[], ubyte[], etc), so it can be copied and kept
 * as long as needed, and it never points at memory owned by the caller or by TagLib. The C TagLib_Variant structure
 * is only built from GC memory for the duration of a call into TagLib,
 * see toCVariant() and toCAttributes().
 */
module taglib.tag_variant;

import std.conv : ConvException, to;
import std.exception : enforce;
import std.string : fromStringz, toStringz;
import std.traits : Unqual;
import std.sumtype : match, SumType, tryMatch;

import taglib.tag_c;

alias VariantType = TagLib_Variant_Type; /// Variant type enum alias

/// The value of a TagVariant which does not have one
struct VariantVoid
{
}

/// Is T a type which can be stored in a TagVariant?
enum isTagVariantType(T) = is(T == bool) || is(T == int) || is(T == uint) || is(T == long) || is(T == ulong)
  || is(T == double) || is(T == string) || is(T == string[]) || is(T == ubyte[]);

/**
 * A value of one of the types used by TagLib complex properties: bool, int, uint, long, ulong, double, string,
 * string[] or ubyte[].
 *
 * The value is copied when it is set and when it is read, so changing an array after creating a TagVariant from it
 * (or after getting it from one) does not change the TagVariant.
 */
struct TagVariant
{
  /**
   * Create a TagVariant from a D value using a template constructor.
   * Params:
   *   T = The value type
   *   val = The value to assign to the new TagVariant structure
   */
  this(T)(T val)
    if (isTagVariantType!(Unqual!T))
  {
    set(val);
  }

  /**
   * Create a TagVariant from a C TagLib_Variant. The value is copied, so the C variant can be freed afterwards.
   * Params:
   *   variant = The TagLib_Variant from C code
   */
  this(ref const(TagLib_Variant) variant)
  {
    switch (variant.type) with (VariantType)
    {
      case Bool:
        set(variant.boolValue);
        break;
      case Int:
        set(variant.intValue);
        break;
      case UInt:
        set(variant.uIntValue);
        break;
      case LongLong:
        set(variant.longLongValue);
        break;
      case ULongLong:
        set(variant.uLongLongValue);
        break;
      case Double:
        set(variant.doubleValue);
        break;
      case String:
        set(variant.stringValue ? variant.stringValue.fromStringz.idup : "");
        break;
      case StringList:
      {
        string[] strList;

        if (variant.stringListValue)
          for (auto i = 0; variant.stringListValue[i]; i++)
            strList ~= variant.stringListValue[i].fromStringz.idup;

        set(strList);
        break;
      }
      case ByteVector:
        set(variant.size > 0 ? (cast(const(ubyte)*)variant.byteVectorValue)[0 .. variant.size].dup : null);
        break;
      default: // Void or unknown
        break;
    }
  }

  ///
  string toString() const
  {
    final switch (type) with (VariantType)
    {
      case Void: return "<Void>";
      case Bool: return get!bool.to!string;
      case Int: return get!int.to!string;
      case UInt: return get!uint.to!string;
      case LongLong: return get!long.to!string;
      case ULongLong: return get!ulong.to!string;
      case Double: return get!double.to!string;
      case String: return get!string;
      case StringList: return get!(string[]).to!string;
      case ByteVector: return "<ByteVector>";
    }
  }

  /**
   * Convenience method to get the type of the value.
   * Returns: The current type enum
   */
  @property VariantType type() const
  {
    return _value.match!((ref v) => typeOf!(typeof(v)));
  }

  /**
   * Template to get a TagVariant value using a D type. Arrays are copied.
   * Params:
   *   T = The value type
   * Returns: The value
   * Throws: ConvException if the TagVariant does not hold a value of type T
   */
  T get(T)() const
    if (isTagVariantType!T)
  {
    enforce!ConvException(type == typeOf!T, "TagVariant.get: " ~ T.stringof ~ " cannot be used to get VariantType."
      ~ type.to!string);

    static if (is(T == string[]))
    {
      auto vals = _value.tryMatch!((ref const(string[]) v) => v);
      auto res = new string[vals.length];

      foreach (i, s; vals)
        res[i] = s;

      return res;
    }
    else static if (is(T == ubyte[]))
      return _value.tryMatch!((ref const(ubyte[]) v) => v.dup);
    else static if (is(T == string))
      return _value.tryMatch!((ref const(string) v) => v);
    else
      return _value.tryMatch!((T v) => v);
  }

  /**
   * Template to set a TagVariant value using a D type. Arrays are copied.
   * Params:
   *   T = The value type
   *   val = The value to assign
   */
  void set(T)(T val)
    if (isTagVariantType!(Unqual!T))
  {
    static if (is(T == string[]))
      _value = val.dup;
    else static if (is(T == ubyte[]))
      _value = val.dup;
    else
      _value = val;
  }

  /// Convenience method to get a bool from a TagVariant
  bool getBool() const
  {
    return get!bool;
  }

  /// Convenience method to get an int from a TagVariant
  int getInt() const
  {
    return get!int;
  }

  /// Convenience method to get an uint from a TagVariant
  uint getUInt() const
  {
    return get!uint;
  }

  /// Convenience method to get a long from a TagVariant
  long getLong() const
  {
    return get!long;
  }

  /// Convenience method to get a ulong from a TagVariant
  ulong getULong() const
  {
    return get!ulong;
  }

  /// Convenience method to get a double from a TagVariant
  double getDouble() const
  {
    return get!double;
  }

  /// Convenience method to get a string from a TagVariant
  string getString() const
  {
    return get!string;
  }

  /// Convenience method to get a string list from a TagVariant
  string[] getStringList() const
  {
    return get!(string[]);
  }

  /// Convenience method to get a byte array from a TagVariant
  ubyte[] getByteArray() const
  {
    return get!(ubyte[]);
  }

private:
  alias Value = SumType!(VariantVoid, bool, int, uint, long, ulong, double, string, string[], ubyte[]);
  Value _value;
}

private template typeOf(T)
{
  alias U = Unqual!T;

  static if (is(U == VariantVoid))
    enum typeOf = VariantType.Void;
  else static if (is(U == bool))
    enum typeOf = VariantType.Bool;
  else static if (is(U == int))
    enum typeOf = VariantType.Int;
  else static if (is(U == uint))
    enum typeOf = VariantType.UInt;
  else static if (is(U == long))
    enum typeOf = VariantType.LongLong;
  else static if (is(U == ulong))
    enum typeOf = VariantType.ULongLong;
  else static if (is(U == double))
    enum typeOf = VariantType.Double;
  else static if (is(T : const(char)[]))
    enum typeOf = VariantType.String;
  else static if (is(T : const(string)[]))
    enum typeOf = VariantType.StringList;
  else static if (is(T : const(ubyte)[]))
    enum typeOf = VariantType.ByteVector;
  else
    static assert(0, "Unsupported type " ~ T.stringof ~ " for TagVariant");
}

/**
 * Make a C TagLib_Variant from a TagVariant, for passing to TagLib.
 *
 * The C structure only holds raw pointers, which point to ordinary GC memory allocated here (string copies made
 * with toStringz and new arrays). This is safe as long as the returned structure is only used during the call
 * into TagLib: the GC scans the stack, registers and GC allocated arrays which hold these pointers, and TagLib
 * copies everything it is given before it returns. GC pointers must never be stored in memory allocated by
 * malloc(), which the GC does not scan.
 * Params:
 *   val = The TagVariant
 * Returns: The C TagLib_Variant
 */
package TagLib_Variant toCVariant(const(TagVariant) val)
{
  TagLib_Variant res;
  res.type = val.type;

  switch (res.type) with (VariantType)
  {
    case Bool:
      res.boolValue = val.get!bool;
      break;
    case Int:
      res.intValue = val.get!int;
      break;
    case UInt:
      res.uIntValue = val.get!uint;
      break;
    case LongLong:
      res.longLongValue = val.get!long;
      break;
    case ULongLong:
      res.uLongLongValue = val.get!ulong;
      break;
    case Double:
      res.doubleValue = val.get!double;
      break;
    case String:
      res.stringValue = cast(char*)val.get!string.toStringz;
      break;
    case StringList:
    {
      auto strs = val.get!(string[]);
      auto list = new char*[strs.length + 1];

      foreach (i, str; strs)
        list[i] = cast(char*)str.toStringz;

      list[strs.length] = null; // TagLib reads the list up to the null pointer
      res.stringListValue = list.ptr;
      break;
    }
    case ByteVector:
    {
      auto bytes = val.get!(ubyte[]);
      res.byteVectorValue = cast(char*)bytes.ptr;
      res.size = cast(uint)bytes.length;
      break;
    }
    default: // Void
      break;
  }

  return res;
}

/**
 * Make a null terminated array of C complex property attributes from a map of keys to values, for passing to
 * TagLib. Like toCVariant(), it uses GC memory and is only valid during the call into TagLib.
 * Params:
 *   entry = The map of keys to TagVariant values
 * Returns: The attribute array
 */
package TagLib_Complex_Property_Attribute** toCAttributes(const(TagVariant[string]) entry)
{
  auto attrs = new TagLib_Complex_Property_Attribute[entry.length];
  auto ptrs = new TagLib_Complex_Property_Attribute*[entry.length + 1];
  size_t i;

  foreach (key, ref val; entry)
  {
    attrs[i].key = cast(char*)key.toStringz;
    attrs[i].value = toCVariant(val);
    ptrs[i] = &attrs[i];
    i++;
  }

  ptrs[entry.length] = null;
  return ptrs.ptr;
}

unittest // Values are copied
{
  string[] names = ["a", "b"];
  ubyte[] bytes = [1, 2, 3];
  auto namesVar = TagVariant(names);
  auto bytesVar = TagVariant(bytes);

  names[0] = "changed";
  bytes[0] = 99;
  assert(namesVar.getStringList == ["a", "b"]);
  assert(bytesVar.getByteArray == [1, 2, 3]);

  auto got = bytesVar.getByteArray;
  got[1] = 98;
  assert(bytesVar.getByteArray == [1, 2, 3]);

  auto copy = bytesVar; // Copies are independent too
  bytesVar.set("text");
  assert(copy.getByteArray == [1, 2, 3]);
  assert(bytesVar.getString == "text");
}

unittest // Types
{
  assert(TagVariant.init.type == VariantType.Void);
  assert(TagVariant(true).type == VariantType.Bool);
  assert(TagVariant(1).type == VariantType.Int);
  assert(TagVariant(1u).type == VariantType.UInt);
  assert(TagVariant(1L).type == VariantType.LongLong);
  assert(TagVariant(1UL).type == VariantType.ULongLong);
  assert(TagVariant(1.5).type == VariantType.Double);
  assert(TagVariant("s").type == VariantType.String);
  assert(TagVariant(["s"]).type == VariantType.StringList);
  assert(TagVariant(cast(ubyte[])[1]).type == VariantType.ByteVector);

  auto v = TagVariant(5u);
  assert(v.getUInt == 5);

  bool threw;
  try
    v.getInt;
  catch (ConvException)
    threw = true;

  assert(threw);
  assert(TagVariant("x").toString == "x");
  assert(TagVariant(["a", "b"]).toString == `["a", "b"]`);
}

unittest // C variants, including conversion back to TagVariant which copies the data
{
  auto strListVar = TagVariant(["one", "two"]);
  auto bytesVar = TagVariant(cast(ubyte[])[7, 8, 9]);
  auto strVar = TagVariant("text");
  auto strList = toCVariant(strListVar);
  auto bytes = toCVariant(bytesVar);
  auto str = toCVariant(strVar);

  assert(strList.type == VariantType.StringList);
  assert(strList.stringListValue[0].fromStringz == "one");
  assert(strList.stringListValue[1].fromStringz == "two");
  assert(strList.stringListValue[2] is null); // Null terminated
  assert(bytes.size == 3 && (cast(ubyte*)bytes.byteVectorValue)[2] == 9);
  assert(str.stringValue.fromStringz == "text");

  auto attrs = toCAttributes(["key": TagVariant(1), "other": TagVariant(2.5)]);
  assert(attrs[0] !is null && attrs[1] !is null && attrs[2] is null);

  // The TagVariants made from them are copies
  auto fromC = [TagVariant(strList), TagVariant(bytes), TagVariant(str)];
  assert(fromC[0].getStringList == ["one", "two"]);
  assert(fromC[1].getByteArray == [7, 8, 9]);
  assert(fromC[2].getString == "text");

  // Change the C memory, the TagVariants must not depend on it
  (cast(char*)str.stringValue)[0] = 'T';
  (cast(ubyte*)bytes.byteVectorValue)[0] = 0;
  (cast(char*)strList.stringListValue[0])[0] = 'O';
  assert(fromC[0].getStringList == ["one", "two"]);
  assert(fromC[1].getByteArray == [7, 8, 9]);
  assert(fromC[2].getString == "text");

  // Empty arrays
  auto emptyList = toCVariant(TagVariant(string[].init));
  assert(emptyList.stringListValue !is null && emptyList.stringListValue[0] is null);
  auto emptyBytes = toCVariant(TagVariant(ubyte[].init));
  assert(emptyBytes.size == 0 && TagVariant(emptyBytes).getByteArray.length == 0);
}
