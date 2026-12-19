
package scripting;

import scripting.SXCToken.SXCTokenType;
import scripting.SXCToken.SXCTokenType.*;
import scripting.SXCExpression;
import scripting.SXCStatement;

class SXCParser
{
    private var tokens:Array<SXCToken>;
    private var current:Int = 0;

    public function new(tokens:Array<SXCToken>)
    {
        this.tokens = tokens;
    }

    public function parse():Array<SXCStatement>
    {
        var statements:Array<SXCStatement> = [];

        while (!isAtEnd())
            statements.push(declaration());

        return statements;
    }

    private function declaration():SXCStatement
    {
        if (match([VAR]))
            return varDeclaration(false);

        if (match([CONST]))
            return varDeclaration(true);

        if (match([FUNCTION]))
            return functionDeclaration();

        return statement();
    }

    private function varDeclaration(isConstant:Bool):SXCStatement
    {
        var name = consume(IDENTIFIER, "Expected variable name.");
        var initializer:SXCExpression = null;

        if (match([ASSIGN]))
            initializer = expression();

        consume(SEMICOLON, "Expected ';' after declaration.");

        if (isConstant)
        {
            if (initializer == null)
                throw error(name, "Constants require an initializer.");

            return Const(name.lexeme, initializer);
        }

        return Var(name.lexeme, initializer);
    }

    private function functionDeclaration():SXCStatement
    {
        var name = consume(IDENTIFIER, "Expected function name.");

        consume(LEFT_PAREN, "Expected '(' after function name.");

        var parameters:Array<String> = [];

        if (!check(RIGHT_PAREN))
        {
            do
            {
                parameters.push(
                    consume(IDENTIFIER, "Expected parameter name.").lexeme
                );
            }
            while (match([COMMA]));
        }

        consume(RIGHT_PAREN, "Expected ')' after parameters.");
        consume(LEFT_BRACE, "Expected '{' before function body.");

        var body = blockContents();

        return Function(name.lexeme, parameters, body);
    }

    private function statement():SXCStatement
    {
        if (match([IF]))
            return ifStatement();
        
        if (match([RETURN]))
           return returnStatement();

        if (match([WHILE]))
            return whileStatement();

        if (match([LEFT_BRACE]))
            return Block(blockContents());

        return expressionStatement();
    }

    private function ifStatement():SXCStatement
    {
        consume(LEFT_PAREN, "Expected '(' after if.");

        var condition = expression();

        consume(RIGHT_PAREN, "Expected ')' after condition.");

        var thenBranch = statement();
        var elseBranch:SXCStatement = null;

        if (match([ELSE]))
            elseBranch = statement();

        return If(condition, thenBranch, elseBranch);
    }

    private function whileStatement():SXCStatement
    {
        consume(LEFT_PAREN, "Expected '(' after while.");

        var condition = expression();

        consume(RIGHT_PAREN, "Expected ')' after condition.");

        var body = statement();

        return While(condition, body);
    }

    private function blockContents():Array<SXCStatement>
    {
        var statements:Array<SXCStatement> = [];

        while (!check(RIGHT_BRACE) && !isAtEnd())
            statements.push(declaration());

        consume(RIGHT_BRACE, "Expected '}' after block.");

        return statements;
    }

    
private function returnStatement():SXCStatement
{
    var value:SXCExpression = null;

    if (!check(SEMICOLON))
        value = expression();

    consume(
        SEMICOLON,
        "Expected ';' after return."
    );

    if (value == null)
        value = Literal(SXCValue.VNull);

    return Return(value);
}


    private function expressionStatement():SXCStatement
    {
        var expr = expression();

        consume(SEMICOLON, "Expected ';' after expression.");

        return Expression(expr);
    }

    private function expression():SXCExpression
    {
        return assignment();
    }

    private function assignment():SXCExpression
    {
        var expr = or();

        if (match([ASSIGN]))
        {
            var equals = previous();
            var value = assignment();

            return switch (expr)
            {
                case Variable(name):
                    Assign(name, value);

                case Get(object, name):
                    Set(object, name, value);

                default:
                    throw error(equals, "Invalid assignment target.");
            };
        }

        return expr;
    }

    private function or():SXCExpression
    {
        var expr = and();

        while (match([OR]))
        {
            var operator = previous();
            var right = and();

            expr = Logical(expr, operator, right);
        }

        return expr;
    }

    private function and():SXCExpression
    {
        var expr = equality();

        while (match([AND]))
        {
            var operator = previous();
            var right = equality();

            expr = Logical(expr, operator, right);
        }

        return expr;
    }

    private function equality():SXCExpression
    {
        var expr = comparison();

        while (match([EQUAL, NOT_EQUAL]))
        {
            var operator = previous();
            var right = comparison();

            expr = Binary(expr, operator, right);
        }

        return expr;
    }

    private function comparison():SXCExpression
    {
        var expr = term();

        while (match([
            GREATER,
            GREATER_EQUAL,
            LESS,
            LESS_EQUAL
        ]))
        {
            var operator = previous();
            var right = term();

            expr = Binary(expr, operator, right);
        }

        return expr;
    }

    private function term():SXCExpression
    {
        var expr = factor();

        while (match([PLUS, MINUS]))
        {
            var operator = previous();
            var right = factor();

            expr = Binary(expr, operator, right);
        }

        return expr;
    }

    private function factor():SXCExpression
    {
        var expr = unary();

        while (match([MULTIPLY, DIVIDE, MODULO]))
        {
            var operator = previous();
            var right = unary();

            expr = Binary(expr, operator, right);
        }

        return expr;
    }

    private function unary():SXCExpression
    {
        if (match([NOT, MINUS]))
        {
            var operator = previous();
            var right = unary();

            return Unary(operator, right);
        }

        return call();
    }

    private function call():SXCExpression
    {
        var expr = primary();

        while (true)
        {
            if (match([LEFT_PAREN]))
            {
                expr = finishCall(expr);
            }
            else if (match([DOT]))
            {
                var name = consume(
                    IDENTIFIER,
                    "Expected property name after '.'."
                );

                expr = Get(expr, name.lexeme);
            }
            else
            {
                break;
            }
        }

        return expr;
    }

    private function finishCall(callee:SXCExpression):SXCExpression
    {
        var arguments:Array<SXCExpression> = [];

        if (!check(RIGHT_PAREN))
        {
            do
            {
                arguments.push(expression());
            }
            while (match([COMMA]));
        }

        consume(RIGHT_PAREN, "Expected ')' after arguments.");

        return Call(callee, arguments);
    }

    private function primary():SXCExpression
    {
        if (match([FALSE]))
            return Literal(VBool(false));

        if (match([TRUE]))
            return Literal(VBool(true));

        if (match([NULL]))
            return Literal(VNull);

        if (match([NUMBER, STRING]))
            return Literal(previous().literal);

        if (match([IDENTIFIER]))
            return Variable(previous().lexeme);

        if (match([LEFT_PAREN]))
        {
            var expr = expression();

            consume(RIGHT_PAREN, "Expected ')' after expression.");

            return Grouping(expr);
        }

        throw error(peek(), "Expected expression.");
    }

    private function match(types:Array<SXCTokenType>):Bool
    {
        for (type in types)
        {
            if (check(type))
            {
                advance();
                return true;
            }
        }

        return false;
    }

    private function consume(
        type:SXCTokenType,
        message:String
    ):SXCToken
    {
        if (check(type))
            return advance();

        throw error(peek(), message);
    }

    private function check(type:SXCTokenType):Bool
    {
        if (isAtEnd())
            return type == EOF;

        return peek().type == type;
    }

    private function advance():SXCToken
    {
        if (!isAtEnd())
            current++;

        return previous();
    }

    private function isAtEnd():Bool
    {
        return peek().type == EOF;
    }

    private function peek():SXCToken
    {
        return tokens[current];
    }

    private function previous():SXCToken
    {
        return tokens[current - 1];
    }

    private function error(
        token:SXCToken,
        message:String
    ):String
    {
        return 'SXC Parser Error [${token.line}:${token.column}]: $message';
    }
}
