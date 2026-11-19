module SAT.DPLL
  ( solve
  , dpll
  , unitPropagate
  , assignLit
  , chooseVar
  ) where

import SAT.Types

solve :: CNF -> Maybe Assignment
solve = undefined

dpll :: [Clause] -> Assignment -> Maybe Assignment
dpll = undefined

unitPropagate :: [Clause] -> Assignment -> Maybe ([Clause], Assignment)
unitPropagate = undefined

assignLit :: Lit -> [Clause] -> [Clause]
assignLit = undefined

chooseVar :: [Clause] -> Maybe Var
chooseVar = undefined
