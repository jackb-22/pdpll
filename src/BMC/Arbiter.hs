module BMC.Arbiter
  ( Input
  , State
  , arbiter
  , sticky
  , unroll
  , replay
  , inputs
  ) where

import Control.Monad (replicateM)
import qualified Data.IntSet as IntSet
import SAT.Types (Assignment, CNF (..), Var)

type Input = (Bool, Bool)

type State = (Bool, Bool, Bool)

arbiter :: Input -> State -> State
arbiter (r0, r1) (_, _, p) = (g0, g1, g0 || p && not g1)  -- p favours client 1; a grant passes it on
  where
    g0 = r0 && (not r1 || not p)
    g1 = r1 && (not r0 || p)

sticky :: Input -> State -> State
sticky (r0, r1) (_, h1, p) = (g0, g1, g0 || p && not g1)  -- client 1 holds its grant regardless
  where
    g0 = r0 && (not r1 || not p)
    g1 = r1 && (not r0 || p || h1)

unroll :: (Input -> State -> State) -> Int -> CNF
unroll step k = CNF (5 * (k + 1)) (initial ++ transitions ++ [[at k k 3], [at k k 4]])
  where
    lit x b = if b then x else negate x
    initial = [[negate (at k 0 i)] | i <- [3, 4, 5]]
    transitions =  -- biere et al. (1999), sec. 4: one cycle unrolled per step
      [ [lit (at k t i) (not b) | (i, b) <- zip [1 ..] row] ++ [lit (at k (t + 1) j) b']
      | t <- [0 .. k - 1]
      , row@[r0, r1, g0, g1, p] <- replicateM 5 [False, True]  -- each row forces the next bits
      , let (g0', g1', p') = step (r0, r1) (g0, g1, p)
      , (j, b') <- zip [3, 4, 5] [g0', g1', p']
      ]

inputs :: Int -> Assignment -> [Input]
inputs k m = [(IntSet.member (at k t 1) s, IntSet.member (at k t 2) s) | t <- [0 .. k - 1]]
  where
    s = IntSet.fromList m

at :: Int -> Int -> Int -> Var
at k t i = 5 * (k - t) + i  -- last cycle numbered first, so dpll reasons back from the violation

replay :: (Input -> State -> State) -> [Input] -> [State]
replay step = scanl (flip step) (False, False, False)
