
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "interpreter.h"

#define MAX_VARIABLES 1000

typedef enum {
    VALUE_NUM,
    VALUE_STR
} ValueType;

typedef struct {
    ValueType type;
    double number;
    char *string;
} Value;

typedef struct {
    char *name;
    Value value;
} Symbol;

static Symbol symbols[MAX_VARIABLES];
static int symbol_count = 0;
static int runtime_failed = 0;

/* Create a new AST node */
Node *new_node(NodeKind kind, int line) {
    Node *node = calloc(1, sizeof(Node));

    if (!node) {
        fprintf(stderr, "Memory allocation failed\n");
        exit(1);
    }

    node->kind = kind;
    node->line = line;

    return node;
}

Node *make_num(double value, int line) {
    Node *node = new_node(NODE_NUM, line);
    node->number = value;
    return node;
}

Node *make_str(char *value, int line) {
    Node *node = new_node(NODE_STR, line);
    node->name = value;
    return node;
}

Node *make_bool(int value, int line) {
    Node *node = new_node(NODE_BOOL, line);
    node->boolean = value;
    return node;
}

Node *make_id(char *name, int line) {
    Node *node = new_node(NODE_ID, line);
    node->name = name;
    return node;
}

Node *make_op(char *op, Node *left, Node *right, int line) {
    Node *node = new_node(NODE_OP, line);
    node->name = op;
    node->a = left;
    node->b = right;
    return node;
}

Node *make_neg(Node *expr, int line) {
    Node *node = new_node(NODE_NEG, line);
    node->a = expr;
    return node;
}

Node *make_var(char *name, Node *value, int line) {
    Node *node = new_node(NODE_VAR, line);
    node->name = name;
    node->a = value;
    return node;
}

Node *make_assign(char *name, Node *value, int line) {
    Node *node = new_node(NODE_ASSIGN, line);
    node->name = name;
    node->a = value;
    return node;
}

Node *make_print(Node *value, int line) {
    Node *node = new_node(NODE_PRINT, line);
    node->a = value;
    return node;
}

Node *make_block(Node *statements, int line) {
    Node *node = new_node(NODE_BLOCK, line);
    node->a = statements;
    return node;
}

Node *make_if(Node *condition, Node *then_part,
              Node *else_part, int line) {
    Node *node = new_node(NODE_IF, line);
    node->a = condition;
    node->b = then_part;
    node->c = else_part;
    return node;
}

Node *make_for(Node *init, Node *condition, Node *step,
               Node *body, int line) {
    Node *node = new_node(NODE_FOR, line);
    node->a = init;
    node->b = condition;
    node->c = step;
    node->d = body;
    return node;
}

/* Print indentation */
static void spaces(int indent) {
    int i;

    for (i = 0; i < indent; i++)
        printf(" ");
}

/* Print AST */
void print_tree(Node *node, int indent) {
    while (node) {
        spaces(indent);

        switch (node->kind) {
            case NODE_NUM:
                printf("NUM %g\n", node->number);
                break;

            case NODE_STR:
                printf("STR \"%s\"\n", node->name);
                break;

            case NODE_BOOL:
                printf("BOOL %s\n",
                       node->boolean ? "true" : "false");
                break;

            case NODE_ID:
                printf("ID %s\n", node->name);
                break;

            case NODE_OP:
                printf("OP %s\n", node->name);
                print_tree(node->a, indent + 2);
                print_tree(node->b, indent + 2);
                break;

            case NODE_NEG:
                printf("NEG\n");
                print_tree(node->a, indent + 2);
                break;

            case NODE_VAR:
                printf("VAR %s\n", node->name);
                if (node->a)
                    print_tree(node->a, indent + 2);
                break;

            case NODE_ASSIGN:
                printf("ASSIGN %s\n", node->name);
                print_tree(node->a, indent + 2);
                break;

            case NODE_PRINT:
                printf("PRINT\n");
                print_tree(node->a, indent + 2);
                break;

            case NODE_BLOCK:
                printf("BLOCK\n");
                print_tree(node->a, indent + 2);
                break;

            case NODE_IF:
                printf("IF\n");

                spaces(indent + 2);
                printf("COND\n");
                print_tree(node->a, indent + 4);

                spaces(indent + 2);
                printf("THEN\n");
                print_tree(node->b, indent + 4);

                if (node->c) {
                    spaces(indent + 2);
                    printf("ELSE\n");
                    print_tree(node->c, indent + 4);
                }
                break;

            case NODE_FOR:
                printf("FOR\n");

                spaces(indent + 2);
                printf("INIT\n");
                print_tree(node->a, indent + 4);

                spaces(indent + 2);
                printf("COND\n");
                print_tree(node->b, indent + 4);

                spaces(indent + 2);
                printf("STEP\n");
                print_tree(node->c, indent + 4);

                spaces(indent + 2);
                printf("BODY\n");
                print_tree(node->d, indent + 4);
                break;
        }

        node = node->next;
    }
}

/* Find a variable in the global symbol table */
static int find_symbol(const char *name) {
    int i;

    for (i = 0; i < symbol_count; i++) {
        if (strcmp(symbols[i].name, name) == 0)
            return i;
    }

    return -1;
}

/* Runtime error */
static void runtime_error(int line, const char *message) {
    if (!runtime_failed) {
        printf("#%d runtime error: %s\n", line, message);
        runtime_failed = 1;
    }
}

/* Create numeric value */
static Value number_value(double number) {
    Value value;

    value.type = VALUE_NUM;
    value.number = number;
    value.string = NULL;

    return value;
}

/* Create string value */
static Value string_value(char *string) {
    Value value;

    value.type = VALUE_STR;
    value.number = 0;
    value.string = string;

    return value;
}

/* Evaluate an expression */
static Value eval(Node *node) {
    Value left, right, result;
    int index;
    double a, b;
    char message[128];

    if (!node || runtime_failed)
        return number_value(0);

    switch (node->kind) {
        case NODE_NUM:
            return number_value(node->number);

        case NODE_STR:
            return string_value(node->name);

        case NODE_BOOL:
            return number_value(node->boolean ? 1 : 0);

        case NODE_ID:
            index = find_symbol(node->name);

            if (index == -1) {
                snprintf(message, sizeof(message),
                         "undeclared variable %s", node->name);
                runtime_error(node->line, message);
                return number_value(0);
            }

            return symbols[index].value;

        case NODE_NEG:
    left = eval(node->a);
    if (runtime_failed) return number_value(0);

    if (left.type != VALUE_NUM) {
        runtime_error(node->line, "bad operands for unary -");
        return number_value(0);
    }

    if (left.number == 0)
        return number_value(0);

    return number_value(-left.number);

        case NODE_OP:
            left = eval(node->a);

            if (runtime_failed)
                return number_value(0);

            right = eval(node->b);

            if (runtime_failed)
                return number_value(0);

            if (strcmp(node->name, "+") == 0) {
                if (left.type == VALUE_NUM &&
                    right.type == VALUE_NUM) {
                    return number_value(left.number + right.number);
                }

                if (left.type == VALUE_STR &&
                    right.type == VALUE_STR) {
                    size_t size = strlen(left.string) +
                                  strlen(right.string) + 1;

                    char *joined = malloc(size);

                    if (!joined) {
                        fprintf(stderr, "Memory allocation failed\n");
                        exit(1);
                    }

                    strcpy(joined, left.string);
                    strcat(joined, right.string);

                    return string_value(joined);
                }

                runtime_error(node->line, "bad operands for +");
                return number_value(0);
            }

            if (left.type != VALUE_NUM ||
                right.type != VALUE_NUM) {
                snprintf(message, sizeof(message),
                         "bad operands for %s", node->name);
                runtime_error(node->line, message);
                return number_value(0);
            }

            a = left.number;
            b = right.number;

            if (strcmp(node->name, "-") == 0)
                return number_value(a - b);

            if (strcmp(node->name, "*") == 0)
                return number_value(a * b);

            if (strcmp(node->name, "/") == 0) {
                if (b == 0) {
                    runtime_error(node->line, "division by zero");
                    return number_value(0);
                }

                return number_value(a / b);
            }

            if (strcmp(node->name, "%") == 0) {
                if (b == 0) {
                    runtime_error(node->line, "division by zero");
                    return number_value(0);
                }

                return number_value((double)((long long)a %
                                             (long long)b));
            }

            if (strcmp(node->name, "<") == 0)
                return number_value(a < b);

            if (strcmp(node->name, "<=") == 0)
                return number_value(a <= b);

            if (strcmp(node->name, ">") == 0)
                return number_value(a > b);

            if (strcmp(node->name, ">=") == 0)
                return number_value(a >= b);

            if (strcmp(node->name, "==") == 0)
                return number_value(a == b);

            if (strcmp(node->name, "!=") == 0)
                return number_value(a != b);

            return number_value(0);

        default:
            return number_value(0);
    }
}

/* Execute statements */
void exec(Node *node) {
    Value value, condition;
    int index;
    char message[128];

    while (node && !runtime_failed) {
        switch (node->kind) {
            case NODE_VAR:
                if (find_symbol(node->name) != -1) {
                    snprintf(message, sizeof(message),
                             "already declared %s", node->name);
                    runtime_error(node->line, message);
                    break;
                }

                if (symbol_count >= MAX_VARIABLES) {
                    runtime_error(node->line,
                                  "symbol table is full");
                    break;
                }

                if (node->a)
                    value = eval(node->a);
                else
                    value = number_value(0);

                if (runtime_failed)
                    break;

                symbols[symbol_count].name = node->name;
                symbols[symbol_count].value = value;
                symbol_count++;
                break;

            case NODE_ASSIGN:
                index = find_symbol(node->name);

                if (index == -1) {
                    snprintf(message, sizeof(message),
                             "undeclared variable %s", node->name);
                    runtime_error(node->line, message);
                    break;
                }

                value = eval(node->a);

                if (!runtime_failed)
                    symbols[index].value = value;
                break;

            case NODE_PRINT:
                value = eval(node->a);

                if (!runtime_failed) {
                    if (value.type == VALUE_STR)
                        printf("%s\n", value.string);
                    else
                        printf("%g\n", value.number);
                }
                break;

            case NODE_BLOCK:
                exec(node->a);
                break;

            case NODE_IF:
                condition = eval(node->a);

                if (runtime_failed)
                    break;

                if (condition.type != VALUE_NUM) {
                    runtime_error(node->line,
                                  "condition is not a number");
                    break;
                }

                if (condition.number != 0)
                    exec(node->b);
                else
                    exec(node->c);
                break;

            case NODE_FOR:
                exec(node->a);

                while (!runtime_failed) {
                    condition = eval(node->b);

                    if (runtime_failed)
                        break;

                    if (condition.type != VALUE_NUM) {
                        runtime_error(node->line,
                                      "condition is not a number");
                        break;
                    }

                    if (condition.number == 0)
                        break;

                    exec(node->d);

                    if (runtime_failed)
                        break;

                    exec(node->c);
                }
                break;
        }

        node = node->next;
    }
}
