module SAT.Parallel
  ( Task
  , cubes
  , solveParallel
  ) where

import SAT.Types

type Task = ([Clause], Assignment)

cubes :: Int -> [Clause] -> Assignment -> [Task]
cubes = undefined

solveParallel :: Int -> CNF -> Maybe Assignment
solveParallel = undefined
