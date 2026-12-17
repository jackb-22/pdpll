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
unitPropagate cs a
  | any null cs = Nothing
  | otherwise = case [l | [l] <- cs] of
      l : _ -> unitPropagate (assignLit l cs) (l : a)
      [] -> Just (cs, a)

assignLit :: Lit -> [Clause] -> [Clause]
assignLit l cs = [filter (/= negate l) c | c <- cs, l `notElem` c]  -- unit subsumption, then unit resolution

chooseVar :: [Clause] -> Maybe Var
chooseVar = undefined
