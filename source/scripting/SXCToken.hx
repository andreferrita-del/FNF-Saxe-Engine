
package scripting;

enum SXCTokenType
{
    // Literals
    NUMBER;
    STRING;
    IDENTIFIER;

    // Keywords
    VAR;
    CONST;
    FUNCTION;
    IF;
    ELSE;
    WHILE;
    FOR;
    TRUE;
    FALSE;
    NULL;

    // Operators
    PLUS;
    MINUS;
    MULTIPLY;
    DIVIDE;
    MODULO;

    ASSIGN;
    EQUAL;
    NOT_EQUAL;
    GREATER;
    GREATER_EQUAL;
    LESS;
    LESS_EQUAL;

    AND;
    OR;
    NOT;

    // Symbols
    LEFT_PAREN;
    RIGHT_PAREN;
    LEFT_BRACE;
    RIGHT_BRACE;
    LEFT_BRACKET;
    RIGHT_BRACKET;

    COMMA;
    DOT;
    SEMICOLON;

    // Special
    EOF;
}

class SXCToken
{
    public var type:SXCTokenType;
    public var lexeme:String;
    public var literal:SXCValue;
    public var line:Int;
    public var column:Int;

    public function new(
        type:SXCTokenType,
        lexeme:String,
        literal:SXCValue = null,
        line:Int = 1,
        column:Int = 1
    )
    {
        this.type = type;
        this.lexeme = lexeme;
        this.literal = literal;
        this.line = line;
        this.column = column;
    }

    public function toString():String
    {
        return Std.string(type) + " " + lexeme;
    }
}
