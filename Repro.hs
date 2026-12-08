{- cabal:
build-depends: base, monad-logger, transformers
ghc-options: -O2 -rtsopts "-with-rtsopts=-K1m"
-}
-- Run with: nix run, or: cabal run Repro.hs
--
-- Each loop takes a million steps against an abstract MonadIO, so it goes
-- through the instance dictionaries. With the stack capped at 1MB, a loop
-- that keeps a frame per step dies with "stack overflow".
module Main (main) where

import Control.Exception (SomeException, try)
import Control.Monad (forM_, when)
import Control.Monad.IO.Class (MonadIO, liftIO)
import Control.Monad.Logger (LoggingT, runLoggingT)
import Control.Monad.Trans.Reader (ReaderT, runReaderT)
import Data.IORef (IORef, modifyIORef', newIORef, readIORef)

countdown :: MonadIO m => IORef Int -> m Int
countdown ref = liftIO (modifyIORef' ref (subtract 1) >> readIORef ref)
{-# NOINLINE countdown #-}

viaThen :: MonadIO m => IORef Int -> m ()
viaThen ref = countdown ref >>= \n -> when (n > 0) (countdown ref >> viaThen ref)
{-# NOINLINE viaThen #-}

viaAp :: MonadIO m => IORef Int -> m ()
viaAp ref = countdown ref >>= \n -> when (n > 0) (countdown ref *> viaAp ref)
{-# NOINLINE viaAp #-}

runLogging :: LoggingT IO a -> IO a
runLogging = flip runLoggingT (\_ _ _ _ -> return ())

main :: IO ()
main = forM_ cases $ \(name, run) -> do
  ref <- newIORef 1000000
  result <- try (run ref) :: IO (Either SomeException ())
  putStrLn (name ++ ": " ++ either show (const "ok") result)
  where
    cases =
      [ ("ReaderT () IO, >>", flip runReaderT () . viaThen)
      , ("LoggingT IO, >>", runLogging . viaThen)
      , ("LoggingT IO, *>", runLogging . viaAp)
      , ("ReaderT () (LoggingT IO), >>", runLogging . flip runReaderT () . viaThen)
      ]
