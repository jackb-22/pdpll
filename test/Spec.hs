{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString.Char8 as B
import Data.List (sort)
import SAT.DIMACS
import SAT.Verify
import System.Directory (listDirectory)
import System.Exit (exitFailure)

main :: IO ()
main = do
  fs <- sort <$> listDirectory "data/edge"
  edges <- mapM (edge . ("data/edge/" ++)) fs
  unless (and edges) exitFailure

edge :: FilePath -> IO Bool
edge f = do
  s <- B.readFile f
  let comment = B.takeWhile (/= '\n') s  -- the file's first line names its outcome
      want
        | "c malformed" `B.isPrefixOf` comment = "malformed"
        | otherwise = B.takeWhileEnd (/= ' ') comment
      got = either (const "malformed") (maybe "UNSAT" (const "SAT") . bruteForce) (parseDIMACS s)
  B.putStrLn (B.concat [B.pack f, ": ", got, if got == want then "" else ", expected " <> want])
  return (got == want)
