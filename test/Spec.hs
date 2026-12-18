{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import BMC.Arbiter (arbiter, inputs, replay, sticky, unroll)
import Control.Monad (unless)
import qualified Data.ByteString.Char8 as B
import Data.List (sort)
import Data.Maybe (isJust, isNothing)
import SAT.DIMACS (parseDIMACS, renderDIMACS)
import SAT.DPLL (solve)
import SAT.Parallel (solveParallel)
import SAT.Types (Assignment, CNF (..))
import SAT.Verify (bruteForce, verify)
import System.Directory (listDirectory)
import System.Exit (exitFailure)
import Test.QuickCheck
  ( Gen
  , choose
  , classify
  , elements
  , forAll
  , isSuccess
  , once
  , quickCheckResult
  , vectorOf
  , (.&&.)
  , (===)
  )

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
    caught = maybe False (any (\(g0, g1, _) -> g0 && g1) . replay sticky . inputs 2)
      (solve (unroll sticky 2))
    agreesWithBruteForce c =
      classify (isJust m) "satisfiable"
        (isJust m == isJust (bruteForce c) .&&. maybe True (model c) m)
      where
        m = solve c
    agreesWithSolve c d = isJust m === isJust (solve c) .&&. maybe True (model c) m
      where
        m = solveParallel d c

model :: CNF -> Assignment -> Bool  -- verify alone accepts partial models
model c@(CNF n _) m = verify c m && sort (map abs m) == [1 .. n]

edge :: FilePath -> IO Bool
edge f = do
  s <- B.readFile f
  let comment = B.filter (/= '\r') (B.takeWhile (/= '\n') s)  -- the first line names the outcome
      want
        | "c malformed" `B.isPrefixOf` comment = "malformed"
        | otherwise = B.takeWhileEnd (/= ' ') comment
      outcome c = case [bruteForce c, solve c, solveParallel 2 c] of
        ms | all isNothing ms -> "UNSAT"
           | all (maybe False (model c)) ms -> "SAT"
           | otherwise -> "disagreement"
      got = either (const "malformed") outcome (parseDIMACS s)
  B.putStrLn (B.concat [B.pack f, ": ", got, if got == want then "" else ", expected " <> want])
  return (got == want)

formula :: Gen CNF
formula = do
  n <- choose (1, 8)
  m <- choose (0, 6 * n)
  let lit = choose (1, n) >>= \v -> elements [v, negate v]
  CNF n <$> vectorOf m (choose (1, 3) >>= flip vectorOf lit)
