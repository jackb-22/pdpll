module SAT.DPLL
  ( solve
  , complete
  , dpll
  , unitPropagate
  , assignLit
  , chooseVar
  ) where

import Control.Applicative ((<|>))
import qualified Data.IntSet as IntSet
import SAT.Types

solve :: CNF -> Maybe Assignment
solve (CNF n cs) = complete n <$> dpll cs []

complete :: Int -> Assignment -> Assignment
complete n a = [if IntSet.member (negate v) s then negate v else v | v <- [1 .. n]]
  where
    s = IntSet.fromList a

dpll :: [Clause] -> Assignment -> Maybe Assignment
dpll cs a = do  -- zhang and stickel, fig. 1: split by adjoining the literal as a unit
  (cs', a') <- unitPropagate cs a
  case chooseVar cs' of
    Nothing -> Just a'
    Just v -> dpll ([v] : cs') a' <|> dpll ([negate v] : cs') a'  -- true ere false

unitPropagate :: [Clause] -> Assignment -> Maybe ([Clause], Assignment)
unitPropagate cs a
  | any null cs = Nothing
  | otherwise = case [l | [l] <- cs] of
      l : _ -> unitPropagate (assignLit l cs) (l : a)
      [] -> Just (cs, a)

assignLit :: Lit -> [Clause] -> [Clause]
assignLit l cs = [filter (/= negate l) c | c <- cs, l `notElem` c]  -- unit subsumption, then unit resolution

chooseVar :: [Clause] -> Maybe Var
chooseVar cs = case concat cs of
  [] -> Nothing
  ls -> Just (minimum (map abs ls))
