
package scripting;

using StringTools;

class SXCLexer
{
    private var source:String;
    private var tokens:Array<SXCToken> = [];

    private var start:Int = 0;
    private var current:Int = 0;

    private var line:Int = 1;
    private var column:Int = 1;
    private var startColumn:Int = 1;

    public function new(source:String)
    {
        this.source = source;
    }

    public function scanTokens():Array<SXCToken>
    {
        tokens = [];

        start = 0;
        current = 0;
        line = 1;
        column = 1;

        while (!isAtEnd())
        {
            start = current;
            startColumn = column;
            scanToken();
        }

        tokens.push(new SXCToken(
            EOF,
            "",
            null,
            line,
            column
        ));

        return tokens;
    }

    private function scanToken():Void
    {
        var c = advance();

        switch (c)
        {
            case "(": addToken(LEFT_PAREN);
            case ")": addToken(RIGHT_PAREN);
            case "{": addToken(LEFT_BRACE);
            case "}": addToken(RIGHT_BRACE);
            case "[": addToken(LEFT_BRACKET);
            case "]": addToken(RIGHT_BRACKET);
            case ",": addToken(COMMA);
            case ".": addToken(DOT);
            case ";": addToken(SEMICOLON);

            case "+": addToken(PLUS);
            case "-": addToken(MINUS);
            case "*": addToken(MULTIPLY);
            case "%": addToken(MODULO);

            case "!":
                addToken(match("=") ? NOT_EQUAL : NOT);

            case "=":
                addToken(match("=") ? EQUAL : ASSIGN);

            case ">":
                addToken(match("=") ? GREATER_EQUAL : GREATER);

            case "<":
                addToken(match("=") ? LESS_EQUAL : LESS);

            case "&":
                if (match("&"))
                    addToken(AND);
                else
                    reportError("Expected '&' after '&'.");

            case "|":
                if (match("|"))
                    addToken(OR);
                else
                    reportError("Expected '|' after '|'.");

            case "/":
                if (match("/"))
                {
                    while (peek() != "\n" && !isAtEnd())
                        advance();
                }
                else if (match("*"))
                {
                    blockComment();
                }
                else
                {
                    addToken(DIVIDE);
                }

            case " ", "\r", "\t":
                // Ignore whitespace.

            case "\n":
                line++;
                column = 1;

            case "\"", "'":
                string(c);

            default:
                if (isDigit(c))
                    number();
                else if (isAlpha(c))
                    identifier();
                else
                    reportError("Unexpected character: " + c);
        }
    }

    private function blockComment():Void
    {
        while (!isAtEnd())
        {
            if (peek() == "*" && peekNext() == "/")
            {
                advance();
                advance();
                return;
            }

            if (advance() == "\n")
            {
                line++;
                column = 1;
            }
        }

        reportError("Unterminated block comment.");
    }

    private function string(quote:String):Void
    {
        var value = "";

        while (!isAtEnd() && peek() != quote)
        {
            var c = advance();

            if (c == "\n")
            {
                line++;
                column = 1;
            }

            if (c == "\\")
            {
                if (isAtEnd())
                    break;

                var escaped = advance();

                switch (escaped)
                {
                    case "n": value += "\n";
                    case "t": value += "\t";
                    case "r": value += "\r";
                    case "\"": value += "\"";
                    case "'": value += "'";
                    case "\\": value += "\\";
                    default:
                        value += "\\" + escaped;
                }
            }
            else
            {
                value += c;
            }
        }

        if (isAtEnd())
        {
            reportError("Unterminated string.");
            return;
        }

        advance();

        addToken(STRING, VString(value));
    }

    private function number():Void
    {
        while (isDigit(peek()))
            advance();

        if (peek() == "." && isDigit(peekNext()))
        {
            advance();

            while (isDigit(peek()))
                advance();
        }

        var value = Std.parseFloat(
            source.substring(start, current)
        );

        addToken(NUMBER, VNumber(value));
    }

    private function identifier():Void
    {
        while (isAlphaNumeric(peek()))
            advance();

        var text = source.substring(start, current);

        var type:SXCTokenType = switch (text)
        {
            case "var": VAR;
            case "const": CONST;
            case "function": FUNCTION;
            case "if": IF;
            case "else": ELSE;
            case "while": WHILE;
            case "for": FOR;
            case "true": TRUE;
            case "false": FALSE;
            case "null": NULL;
            default: IDENTIFIER;
        };

        var literal:SXCValue = switch (type)
        {
            case TRUE: VBool(true);
            case FALSE: VBool(false);
            case NULL: VNull;
            default: null;
        };

        addToken(type, literal);
    }

    private function addToken(
        type:SXCTokenType,
        literal:SXCValue = null
    ):Void
    {
        var text = source.substring(start, current);

        tokens.push(new SXCToken(
            type,
            text,
            literal,
            line,
            startColumn
        ));
    }

    private function advance():String
    {
        var c = source.charAt(current);
        current++;
        column++;
        return c;
    }

    private function match(expected:String):Bool
    {
        if (isAtEnd() || peek() != expected)
            return false;

        advance();
        return true;
    }

    private function peek():String
    {
        if (isAtEnd())
            return "\0";

        return source.charAt(current);
    }

    private function peekNext():String
    {
        if (current + 1 >= source.length)
            return "\0";

        return source.charAt(current + 1);
    }

    private function isAtEnd():Bool
    {
        return current >= source.length;
    }

    private function isDigit(c:String):Bool
    {
        return c >= "0" && c <= "9";
    }

    private function isAlpha(c:String):Bool
    {
        return (c >= "a" && c <= "z")
            || (c >= "A" && c <= "Z")
            || c == "_";
    }

    private function isAlphaNumeric(c:String):Bool
    {
        return isAlpha(c) || isDigit(c);
    }

    private function reportError(message:String):Void
    {
        trace(
            "SXC Lexer Error [" +
            line + ":" + startColumn +
            "] " + message
        );
    }
}
