# Nanev (NotANumberEvaluator)

Basic nix deviration interpreter and builder. This is very experimental and not very well made at all

## Building

```sh
zig build # Should get everything wrapped up nicely for you
```

## Objectives 

- [ ] Tokenize `.drv` files so that we can actually work with them 
- [ ] Parse tokens and generate internal representation
- [ ] Generate a single binary through a derivation
- [ ] Try to use this through hooks with actual nix derivation
