module SAT.DPLL
  ( solve
  , complete
  , dpll
  , unitPropagate
  , chooseVar
  ) where

import Control.Applicative ((<|>))
import qualified Data.IntSet as IntSet
import Data.Maybe (mapMaybe)
import SAT.Types (Assignment, CNF (..), Clause, Var)

solve :: CNF -> Maybe Assignment
solve (CNF n cs) = complete n <$> dpll cs []

complete :: Int -> Assignment -> Assignment
complete n a = [if IntSet.member (negate v) s then negate v else v | v <- [1 .. n]]
  where
    s = IntSet.fromList a

dpll :: [Clause] -> Assignment -> Maybe Assignment
dpll cs a = do  -- zhang and stickel (2000), fig. 1: split by adjoining the literal as a unit
  (cs', a') <- unitPropagate cs a
  case chooseVar cs' of
    Nothing -> Just a'
    Just v -> dpll ([v] : cs') a' <|> dpll ([negate v] : cs') a'

unitPropagate :: [Clause] -> Assignment -> Maybe ([Clause], Assignment)
unitPropagate cs a
  | any null cs = Nothing
  | IntSet.null us = Just (cs, a)
  | not (IntSet.disjoint us (IntSet.map negate us)) = Nothing  -- complementary units: refuted
  | otherwise = unitPropagate (mapMaybe (foldr step (Just [])) cs) (IntSet.toList us ++ a)
  where
    us = IntSet.fromList [l | [l] <- cs]
    step l r  -- unit subsumption and resolution, one pass per clause
      | IntSet.member l us = Nothing
      | IntSet.member (negate l) us = r
      | otherwise = (l :) <$> r

chooseVar :: [Clause] -> Maybe Var
chooseVar cs = case concat cs of
  [] -> Nothing
  ls -> Just (minimum (map abs ls))
