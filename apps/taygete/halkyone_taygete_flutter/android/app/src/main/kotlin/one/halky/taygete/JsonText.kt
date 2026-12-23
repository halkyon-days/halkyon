package one.halky.taygete

/**
 * Maps, lists, strings, numbers, booleans and nulls as one line of JSON, for
 * the Loop's file (ADR 0030, D37): Android's `org.json` is a stub in JVM
 * tests, and nothing more is needed.
 */
object JsonText {
  fun of(value: Any?): String = StringBuilder().also { write(it, value) }.toString()

  private fun write(out: StringBuilder, value: Any?) {
    when (value) {
      null -> out.append("null")
      is Boolean -> out.append(value)
      is Float -> number(out, value.toDouble())
      is Double -> number(out, value)
      is Number -> out.append(value.toLong())
      is String -> string(out, value)
      is Map<*, *> -> {
        out.append('{')
        var first = true
        for ((key, item) in value) {
          if (!first) out.append(',')
          first = false
          string(out, key.toString())
          out.append(':')
          write(out, item)
        }
        out.append('}')
      }
      is Iterable<*> -> {
        out.append('[')
        var first = true
        for (item in value) {
          if (!first) out.append(',')
          first = false
          write(out, item)
        }
        out.append(']')
      }
      else -> string(out, value.toString())
    }
  }

  private fun number(out: StringBuilder, value: Double) {
    if (value.isNaN() || value.isInfinite()) out.append("null") else out.append(value)
  }

  private fun string(out: StringBuilder, value: String) {
    out.append('"')
    for (char in value) {
      when {
        char == '"' -> out.append("\\\"")
        char == '\\' -> out.append("\\\\")
        char == '\n' -> out.append("\\n")
        char == '\r' -> out.append("\\r")
        char == '\t' -> out.append("\\t")
        char < ' ' -> out.append(String.format("\\u%04x", char.code))
        else -> out.append(char)
      }
    }
    out.append('"')
  }
}
