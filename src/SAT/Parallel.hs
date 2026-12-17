module SAT.Parallel
  ( Task
  , cubes
  , solveParallel
  ) where

import Control.Parallel.Strategies (parList, rdeepseq, using)
import Data.Foldable (asum)
import SAT.DPLL
import SAT.Types

type Task = ([Clause], Assignment)

cubes :: Int -> [Clause] -> Assignment -> [Task]
cubes d cs a = case unitPropagate cs a of  -- dpll's split, halted after d decisions
  Nothing -> []
  Just (cs', a') -> case chooseVar cs' of
    Just v | d > 0 -> cubes (d - 1) ([v] : cs') a' ++ cubes (d - 1) ([negate v] : cs') a'
    _ -> [(cs', a')]

solveParallel :: Int -> CNF -> Maybe Assignment
solveParallel d (CNF n cs) = complete n <$> asum results  -- first model in task order; the sparks behind it fall to the collector
  where
    results = [dpll ts a | (ts, a) <- cubes d cs []] `using` parList rdeepseq
