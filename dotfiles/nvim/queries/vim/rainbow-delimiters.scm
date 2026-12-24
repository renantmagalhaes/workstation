;;; Override of rainbow-delimiters.nvim's queries/vim/rainbow-delimiters.scm,
;;; ported to the rewritten tree-sitter-vim parser that nvim-treesitter (main)
;;; ships since Dec 2026. The upstream query still targets the old grammar
;;; ("dictionnary" node) and fails to compile, which raises an error in every
;;; Vim buffer and in Lua files with vim.cmd [[...]] injections.
;;; Delete this file once upstream rainbow-delimiters supports the new parser.

(list
  "[" @delimiter
  "]" @delimiter) @container

(dictionary
  "{" @delimiter
  "}" @delimiter) @container

(literal_dictionary
  "#{" @delimiter
  "}" @delimiter) @container

(lambda_expression
  "{" @delimiter
  "}" @delimiter) @container

(parenthesized_expression
  "(" @delimiter
  ")" @delimiter) @container

(call_expression
  "(" @delimiter
  ")" @delimiter) @container

(index_expression
  "[" @delimiter
  "]" @delimiter) @container

(slice_expression
  "[" @delimiter
  "]" @delimiter) @container
