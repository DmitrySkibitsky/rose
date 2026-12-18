import 'connection_profile.dart';

/// The parameter names of [driver]'s built-in function [name], one list
/// per form it has; empty for a function it does not have or whose
/// arguments need no names (one argument, or any number of alike ones).
List<List<String>> builtinParameters(DriverKind driver, String name) {
  final functions = switch (driver) {
    .postgres => _postgres,
    .mariadb => _mariadb,
    .sqlite => _sqlite,
    .access => _access,
  };
  return functions[name.toLowerCase()] ?? const [];
}

const _postgres = {
  'substr': [
    ['string', 'start'],
    ['string', 'start', 'count'],
  ],
  'substring': [
    ['string', 'start'],
    ['string', 'start', 'count'],
  ],
  'replace': [
    ['string', 'from', 'to'],
  ],
  'translate': [
    ['string', 'from', 'to'],
  ],
  'round': [
    ['value', 'digits'],
  ],
  'trunc': [
    ['value', 'digits'],
  ],
  'lpad': [
    ['string', 'length', 'fill'],
  ],
  'rpad': [
    ['string', 'length', 'fill'],
  ],
  'left': [
    ['string', 'n'],
  ],
  'right': [
    ['string', 'n'],
  ],
  'repeat': [
    ['string', 'number'],
  ],
  'strpos': [
    ['string', 'substring'],
  ],
  'split_part': [
    ['string', 'delimiter', 'n'],
  ],
  'regexp_replace': [
    ['string', 'pattern', 'replacement'],
    ['string', 'pattern', 'replacement', 'flags'],
  ],
  'regexp_match': [
    ['string', 'pattern', 'flags'],
  ],
  'regexp_matches': [
    ['string', 'pattern', 'flags'],
  ],
  'regexp_split_to_array': [
    ['string', 'pattern', 'flags'],
  ],
  'regexp_split_to_table': [
    ['string', 'pattern', 'flags'],
  ],
  'string_to_array': [
    ['string', 'delimiter', 'null_string'],
  ],
  'array_to_string': [
    ['array', 'delimiter', 'null_string'],
  ],
  'string_agg': [
    ['value', 'delimiter'],
  ],
  'array_append': [
    ['array', 'element'],
  ],
  'array_prepend': [
    ['element', 'array'],
  ],
  'array_position': [
    ['array', 'element', 'start'],
  ],
  'array_remove': [
    ['array', 'element'],
  ],
  'array_replace': [
    ['array', 'from', 'to'],
  ],
  'array_fill': [
    ['value', 'dimensions', 'lower_bounds'],
  ],
  'array_length': [
    ['array', 'dimension'],
  ],
  'encode': [
    ['bytes', 'format'],
  ],
  'decode': [
    ['string', 'format'],
  ],
  'convert_from': [
    ['bytes', 'encoding'],
  ],
  'convert_to': [
    ['string', 'encoding'],
  ],
  'to_char': [
    ['value', 'format'],
  ],
  'to_date': [
    ['text', 'format'],
  ],
  'to_timestamp': [
    ['text', 'format'],
  ],
  'to_number': [
    ['text', 'format'],
  ],
  'date_trunc': [
    ['field', 'source'],
    ['field', 'source', 'time_zone'],
  ],
  'date_part': [
    ['field', 'source'],
  ],
  'date_bin': [
    ['stride', 'source', 'origin'],
  ],
  'make_date': [
    ['year', 'month', 'day'],
  ],
  'make_time': [
    ['hour', 'min', 'sec'],
  ],
  'make_timestamp': [
    ['year', 'month', 'day', 'hour', 'min', 'sec'],
  ],
  'make_timestamptz': [
    ['year', 'month', 'day', 'hour', 'min', 'sec', 'time_zone'],
  ],
  'generate_series': [
    ['start', 'stop'],
    ['start', 'stop', 'step'],
  ],
  'width_bucket': [
    ['operand', 'low', 'high', 'count'],
  ],
  'mod': [
    ['y', 'x'],
  ],
  'power': [
    ['a', 'b'],
  ],
  'log': [
    ['base', 'value'],
  ],
  'set_config': [
    ['setting_name', 'new_value', 'is_local'],
  ],
  'current_setting': [
    ['setting_name', 'missing_ok'],
  ],
  'setval': [
    ['sequence', 'value'],
    ['sequence', 'value', 'is_called'],
  ],
  'jsonb_set': [
    ['target', 'path', 'new_value'],
    ['target', 'path', 'new_value', 'create_if_missing'],
  ],
  'jsonb_insert': [
    ['target', 'path', 'new_value'],
    ['target', 'path', 'new_value', 'insert_after'],
  ],
  'jsonb_path_query': [
    ['target', 'path'],
    ['target', 'path', 'vars'],
  ],
  'jsonb_path_exists': [
    ['target', 'path'],
    ['target', 'path', 'vars'],
  ],
  'has_table_privilege': [
    ['table', 'privilege'],
    ['user', 'table', 'privilege'],
  ],
};

const _mariadb = {
  'substr': [
    ['str', 'pos'],
    ['str', 'pos', 'len'],
  ],
  'substring': [
    ['str', 'pos'],
    ['str', 'pos', 'len'],
  ],
  'mid': [
    ['str', 'pos', 'len'],
  ],
  'substring_index': [
    ['str', 'delim', 'count'],
  ],
  'replace': [
    ['str', 'from_str', 'to_str'],
  ],
  'insert': [
    ['str', 'pos', 'len', 'newstr'],
  ],
  'round': [
    ['x', 'decimals'],
  ],
  'truncate': [
    ['x', 'decimals'],
  ],
  'format': [
    ['x', 'decimals'],
    ['x', 'decimals', 'locale'],
  ],
  'lpad': [
    ['str', 'len', 'padstr'],
  ],
  'rpad': [
    ['str', 'len', 'padstr'],
  ],
  'left': [
    ['str', 'len'],
  ],
  'right': [
    ['str', 'len'],
  ],
  'repeat': [
    ['str', 'count'],
  ],
  'instr': [
    ['str', 'substr'],
  ],
  'locate': [
    ['substr', 'str'],
    ['substr', 'str', 'pos'],
  ],
  'find_in_set': [
    ['str', 'strlist'],
  ],
  'if': [
    ['condition', 'then', 'else'],
  ],
  'ifnull': [
    ['value', 'default'],
  ],
  'nvl': [
    ['value', 'default'],
  ],
  'date_format': [
    ['date', 'format'],
  ],
  'time_format': [
    ['time', 'format'],
  ],
  'str_to_date': [
    ['str', 'format'],
  ],
  'date_add': [
    ['date', 'interval'],
  ],
  'date_sub': [
    ['date', 'interval'],
  ],
  'datediff': [
    ['end', 'start'],
  ],
  'timestampdiff': [
    ['unit', 'start', 'end'],
  ],
  'timestampadd': [
    ['unit', 'interval', 'datetime'],
  ],
  'makedate': [
    ['year', 'dayofyear'],
  ],
  'maketime': [
    ['hour', 'minute', 'second'],
  ],
  'mod': [
    ['n', 'm'],
  ],
  'pow': [
    ['x', 'y'],
  ],
  'power': [
    ['x', 'y'],
  ],
  'log': [
    ['base', 'x'],
  ],
  'conv': [
    ['n', 'from_base', 'to_base'],
  ],
  'json_extract': [
    ['json', 'path'],
  ],
  'json_value': [
    ['json', 'path'],
  ],
  'json_query': [
    ['json', 'path'],
  ],
  'json_contains': [
    ['json', 'value'],
    ['json', 'value', 'path'],
  ],
  'regexp_replace': [
    ['subject', 'pattern', 'replace'],
  ],
  'regexp_instr': [
    ['subject', 'pattern'],
  ],
  'regexp_substr': [
    ['subject', 'pattern'],
  ],
  'get_lock': [
    ['name', 'timeout'],
  ],
};

const _sqlite = {
  'substr': [
    ['string', 'start'],
    ['string', 'start', 'length'],
  ],
  'substring': [
    ['string', 'start'],
    ['string', 'start', 'length'],
  ],
  'replace': [
    ['string', 'from', 'to'],
  ],
  'round': [
    ['value', 'digits'],
  ],
  'instr': [
    ['string', 'substring'],
  ],
  'trim': [
    ['string', 'characters'],
  ],
  'ltrim': [
    ['string', 'characters'],
  ],
  'rtrim': [
    ['string', 'characters'],
  ],
  'iif': [
    ['condition', 'then', 'else'],
  ],
  'ifnull': [
    ['value', 'default'],
  ],
  'strftime': [
    ['format', 'time'],
  ],
  'like': [
    ['pattern', 'string'],
    ['pattern', 'string', 'escape'],
  ],
  'glob': [
    ['pattern', 'string'],
  ],
  'json_extract': [
    ['json', 'path'],
  ],
  'json_set': [
    ['json', 'path', 'value'],
  ],
  'json_insert': [
    ['json', 'path', 'value'],
  ],
  'json_replace': [
    ['json', 'path', 'value'],
  ],
  'json_each': [
    ['json', 'path'],
  ],
  'json_tree': [
    ['json', 'path'],
  ],
};

const _access = {
  'iif': [
    ['expr', 'truepart', 'falsepart'],
  ],
  'nz': [
    ['value', 'valueifnull'],
  ],
  'mid': [
    ['string', 'start'],
    ['string', 'start', 'length'],
  ],
  'left': [
    ['string', 'length'],
  ],
  'right': [
    ['string', 'length'],
  ],
  'instr': [
    ['string1', 'string2'],
    ['start', 'string1', 'string2'],
  ],
  'replace': [
    ['expression', 'find', 'replace'],
  ],
  'round': [
    ['expression', 'decimals'],
  ],
  'format': [
    ['expression', 'format'],
  ],
  'dateadd': [
    ['interval', 'number', 'date'],
  ],
  'datediff': [
    ['interval', 'date1', 'date2'],
  ],
  'datepart': [
    ['interval', 'date'],
  ],
  'dateserial': [
    ['year', 'month', 'day'],
  ],
  'timeserial': [
    ['hour', 'minute', 'second'],
  ],
  'string': [
    ['number', 'character'],
  ],
  'strcomp': [
    ['string1', 'string2', 'compare'],
  ],
  'dlookup': [
    ['expr', 'domain', 'criteria'],
  ],
};
