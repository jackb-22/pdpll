{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString.Char8 as B
import Data.List (sort)
import Data.Maybe (isJust, isNothing)
import BMC.Arbiter
import SAT.DIMACS
import SAT.DPLL
import SAT.Parallel
import SAT.Types
import SAT.Verify
import System.Directory (listDirectory)
import System.Exit (exitFailure)
import Test.QuickCheck hiding (replay)

main :: IO ()
main = do
  fs <- sort <$> listDirectory "data/edge"
  edges <- mapM (edge . ("data/edge/" ++)) fs
  roundTrip <- quickCheckResult (forAll formula (\c -> parseDIMACS (renderDIMACS c) === Right c))
  agrees <- quickCheckResult (forAll formula agreesWithBruteForce)
  parallel <- quickCheckResult (forAll formula (\c -> forAll (choose (0, 4)) (agreesWithSolve c)))
  bmc <- quickCheckResult (once (safe .&&. caught))
  unless (and edges && all isSuccess [roundTrip, agrees, parallel, bmc]) exitFailure
  where
    safe = all (isNothing . solve . unroll arbiter) [0 .. 12]
    caught = maybe False (any (\(g0, g1, _) -> g0 && g1) . replay sticky . inputs 2) (solve (unroll sticky 2))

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

agreesWithBruteForce :: CNF -> Property
agreesWithBruteForce c =
  classify (isJust m) "satisfiable" (isJust m == isJust (bruteForce c) .&&. maybe True (verify c) m)
  where
    m = solve c

agreesWithSolve :: CNF -> Int -> Property
agreesWithSolve c d = isJust m === isJust (solve c) .&&. maybe True (verify c) m
  where
    m = solveParallel d c

formula :: Gen CNF
formula = do
  n <- choose (1, 8)
  m <- choose (0, 6 * n)
  let lit = choose (1, n) >>= \v -> elements [v, negate v]
  CNF n <$> vectorOf m (choose (1, 3) >>= flip vectorOf lit)
