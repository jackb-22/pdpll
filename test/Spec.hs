{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString.Char8 as B
import Data.List (sort)
import SAT.DIMACS
import SAT.Types
import SAT.Verify
import System.Directory (listDirectory)
import System.Exit (exitFailure)
import Test.QuickCheck

main :: IO ()
main = do
  fs <- sort <$> listDirectory "data/edge"
  edges <- mapM (edge . ("data/edge/" ++)) fs
  roundTrip <- quickCheckResult (forAll formula (\c -> parseDIMACS (renderDIMACS c) === Right c))
  unless (and edges && isSuccess roundTrip) exitFailure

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

formula :: Gen CNF
formula = do
  n <- choose (1, 8)
  m <- choose (0, 6 * n)
  let lit = choose (1, n) >>= \v -> elements [v, negate v]
  CNF n <$> vectorOf m (choose (1, 3) >>= flip vectorOf lit)
