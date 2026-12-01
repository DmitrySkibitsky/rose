/// Character range of one statement in a script: `[start, end)`, from its
/// first token to its terminating `;` (or the end of the text).
typedef StatementRange = ({int start, int end});
