
package scripting;

import scripting.SXCToken.SXCTokenType;

class SXCInterpreter
{
    public var environment:SXCEnvironment;

    public function new()
    {
        environment = new SXCEnvironment();
    }

    public function interpret(
        statements:Array<SXCStatement>
    ):Void
    {
        for (statement in statements)
            execute(statement);
    }

    private function execute(statement:SXCStatement):Void
    {
        switch (statement)
        {
            case Expression(expression):
                evaluate(expression);

            case Var(name, initializer):
                var value = initializer == null
                    ? SXCValue.VNull
                    : evaluate(initializer);

                environment.define(name, value);

            case Const(name, initializer):
                var value = evaluate(initializer);
                environment.define(name, value, true);

            case Block(statements):
                executeBlock(
                    statements,
                    environment.createChild()
                );

            case If(condition, thenBranch, elseBranch):
                if (isTruthy(evaluate(condition)))
                    execute(thenBranch);
                else if (elseBranch != null)
                    execute(elseBranch);

            case While(condition, body):
                var iterations = 0;

                while (isTruthy(evaluate(condition)))
                {
                    execute(body);

                    iterations++;

                    if (iterations > 100000)
                        throw "SXC: Loop iteration limit exceeded.";
                }

            case Function(name, parameters, body):
                var functionValue = new SXCFunction(
                    name,
                    parameters,
                    body,
                    environment
                );

                environment.define(
                    name,
                    SXCValue.VFunction(functionValue)
                );

            case Return(value):
                throw new SXCReturn(evaluate(value));
        }
    }

    private function executeBlock(
        statements:Array<SXCStatement>,
        blockEnvironment:SXCEnvironment
    ):Void
    {
        var previous = environment;

        try
        {
            environment = blockEnvironment;

            for (statement in statements)
                execute(statement);
        }
        catch (error:Dynamic)
        {
            environment = previous;
            throw error;
        }

        environment = previous;
    }

    private function evaluate(
        expression:SXCExpression
    ):SXCValue
    {
        return switch (expression)
        {
            case Literal(value):
                value;

            case Variable(name):
                environment.get(name);

            case Assign(name, value):
                var result = evaluate(value);
                environment.assign(name, result);
                result;

            case Grouping(expression):
                evaluate(expression);

            case Unary(operator, right):
                evaluateUnary(
                    operator.type,
                    evaluate(right)
                );

            case Binary(left, operator, right):
                evaluateBinary(
                    evaluate(left),
                    operator.type,
                    evaluate(right)
                );

            case Logical(left, operator, right):
                var leftValue = evaluate(left);

                if (operator.type == SXCTokenType.OR)
                {
                    if (isTruthy(leftValue))
                        leftValue;
                    else
                        evaluate(right);
                }
                else
                {
                    if (!isTruthy(leftValue))
                        leftValue;
                    else
                        evaluate(right);
                }

            case Call(callee, arguments):
                var functionValue = evaluate(callee);

                switch (functionValue)
                {
                    case VFunction(function):
                        var values:Array<SXCValue> = [];

                        for (argument in arguments)
                            values.push(evaluate(argument));

                        callFunction(function, values);

                    default:
                        throw "SXC: Only functions can be called.";
                }

            case Get(object, name):
                throw "SXC: Object properties are not implemented.";

            case Set(object, name, value):
                throw "SXC: Object properties are not implemented.";
        };
    }

    private function callFunction(
        function:SXCFunction,
        arguments:Array<SXCValue>
    ):SXCValue
    {
        if (arguments.length != function.arity())
        {
            throw 'SXC: Function "${function.name}" expects ' +
                function.arity() + ' arguments.';
        }

        var functionEnvironment =
            function.closure.createChild();

        for (i in 0...function.parameters.length)
        {
            functionEnvironment.define(
                function.parameters[i],
                arguments[i]
            );
        }

        try
        {
            executeBlock(
                function.body,
                functionEnvironment
            );
        }
        catch (error:SXCReturn)
        {
            return error.value;
        }

        return SXCValue.VNull;
    }

    private function evaluateUnary(
        operator:SXCTokenType,
        right:SXCValue
    ):SXCValue
    {
        return switch (operator)
        {
            case MINUS:
                switch (right)
                {
                    case VNumber(value):
                        VNumber(-value);

                    default:
                        throw "SXC: Unary '-' requires a number.";
                };

            case NOT:
                VBool(!isTruthy(right));

            default:
                throw "SXC: Unknown unary operator.";
        };
    }

    private function evaluateBinary(
        left:SXCValue,
        operator:SXCTokenType,
        right:SXCValue
    ):SXCValue
    {
        return switch (operator)
        {
            case PLUS:
                switch ([left, right])
                {
                    case [VNumber(a), VNumber(b)]:
                        VNumber(a + b);

                    case [VString(a), VString(b)]:
                        VString(a + b);

                    case [VString(a), VNumber(b)]:
                        VString(a + Std.string(b));

                    case [VNumber(a), VString(b)]:
                        VString(Std.string(a) + b);

                    default:
                        throw "SXC: Invalid operands for '+'.";
                };

            case MINUS, MULTIPLY, DIVIDE, MODULO,
                 GREATER, GREATER_EQUAL, LESS, LESS_EQUAL:

                var a = requireNumber(left);
                var b = requireNumber(right);

                switch (operator)
                {
                    case MINUS:
                        VNumber(a - b);

                    case MULTIPLY:
                        VNumber(a * b);

                    case DIVIDE:
                        if (b == 0)
                            throw "SXC: Division by zero.";

                        VNumber(a / b);

                    case MODULO:
                        if (b == 0)
                            throw "SXC: Modulo by zero.";

                        VNumber(a % b);

                    case GREATER:
                        VBool(a > b);

                    case GREATER_EQUAL:
                        VBool(a >= b);

                    case LESS:
                        VBool(a < b);

                    case LESS_EQUAL:
                        VBool(a <= b);

                    default:
                        VNull;
                };

            case EQUAL:
                VBool(valuesEqual(left, right));

            case NOT_EQUAL:
                VBool(!valuesEqual(left, right));

            default:
                throw "SXC: Unknown binary operator.";
        };
    }

    private function requireNumber(value:SXCValue):Float
    {
        return switch (value)
        {
            case VNumber(number):
                number;

            default:
                throw "SXC: Expected a number.";
        };
    }

    private function isTruthy(value:SXCValue):Bool
    {
        return switch (value)
        {
            case VNull:
                false;

            case VBool(value):
                value;

            default:
                true;
        };
    }

    private function valuesEqual(
        a:SXCValue,
        b:SXCValue
    ):Bool
    {
        return switch ([a, b])
        {
            case [VNull, VNull]:
                true;

            case [VBool(x), VBool(y)]:
                x == y;

            case [VNumber(x), VNumber(y)]:
                x == y;

            case [VString(x), VString(y)]:
                x == y;

            default:
                false;
        };
    }
}
