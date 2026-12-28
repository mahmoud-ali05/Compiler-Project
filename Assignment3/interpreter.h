
#ifndef INTERPRETER_H
#define INTERPRETER_H

typedef enum {
    NODE_NUM,
    NODE_STR,
    NODE_BOOL,
    NODE_ID,

    NODE_OP,
    NODE_NEG,

    NODE_VAR,
    NODE_ASSIGN,
    NODE_PRINT,
    NODE_BLOCK,
    NODE_IF,
    NODE_FOR
} NodeKind;

typedef struct Node {
    NodeKind kind;
    int line;

    char *name;
    double number;
    int boolean;

    struct Node *a;
    struct Node *b;
    struct Node *c;
    struct Node *d;

    struct Node *next;
} Node;

/* Node creation */
Node *new_node(NodeKind kind, int line);
Node *make_num(double value, int line);
Node *make_str(char *value, int line);
Node *make_bool(int value, int line);
Node *make_id(char *name, int line);
Node *make_op(char *op, Node *left, Node *right, int line);
Node *make_neg(Node *expr, int line);
Node *make_var(char *name, Node *value, int line);
Node *make_assign(char *name, Node *value, int line);
Node *make_print(Node *value, int line);
Node *make_block(Node *statements, int line);
Node *make_if(Node *condition, Node *then_part,
              Node *else_part, int line);
Node *make_for(Node *init, Node *condition, Node *step,
               Node *body, int line);

/* AST and execution */
void print_tree(Node *node, int indent);
void exec(Node *node);

#endif
