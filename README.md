# monad-logger `*>` stack growth repro

`LoggingT`'s `Applicative` instance defines only `pure` and `<*>`, so `*>`
falls back to `(id <$ a) <*> b`. Over `IO` that runs `b` in non-tail
position, so a loop through `*>` keeps a stack frame per iteration. That
includes `forever`, and `>>` in `ReaderT r (LoggingT IO)`, because
`ReaderT` defines `>>` as `*>`.

[`Repro.hs`](Repro.hs) runs a million iterations of a few loops written
against an abstract `MonadIO`, with the stack capped at 1MB.

Against monad-logger 0.3.42 from nixpkgs:

```
$ nix run
ReaderT () IO, >>: ok
LoggingT IO, >>: ok
LoggingT IO, *>: stack overflow
ReaderT () (LoggingT IO), >>: stack overflow
```

With `*>`, `<*` and `liftA2` defined for `LoggingT`
([codedownio/monad-logger@logging-t-applicative-tail](https://github.com/codedownio/monad-logger/tree/logging-t-applicative-tail)):

```
$ nix run .#patched
ReaderT () IO, >>: ok
LoggingT IO, >>: ok
LoggingT IO, *>: ok
ReaderT () (LoggingT IO), >>: ok
```
