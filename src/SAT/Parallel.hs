module SAT.Parallel
  ( solveParallel
  ) where

import Control.Parallel.Strategies (parList, rdeepseq, using)
import Data.Foldable (asum)
import SAT.DPLL (chooseVar, complete, dpll, unitPropagate)
import SAT.Types (Assignment, CNF (..))

solveParallel :: Int -> CNF -> Maybe Assignment
solveParallel d (CNF n cs) = complete n <$> case [a | ([], a) <- ts] of
  a : _ -> Just a  -- a cube without clauses is a model already
  [] -> asum results  -- first model in task order; only sparks not yet begun fall to the collector
  where
    ts = cubes d cs []
    results = [dpll c a | (c, a) <- ts] `using` parList rdeepseq
    cubes k c a = case unitPropagate c a of  -- heule et al. (2012), sec. 4: dpll's split, to depth k
      Nothing -> []
      Just (c', a') -> case chooseVar c' of
        Just v | k > 0 -> cubes (k - 1) ([v] : c') a' ++ cubes (k - 1) ([negate v] : c') a'
        _ -> [(c', a')]
