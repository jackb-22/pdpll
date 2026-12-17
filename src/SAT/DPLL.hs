module SAT.DPLL
  ( solve
  , complete
  , dpll
  , unitPropagate
  , assignLits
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
  | IntSet.null us = Just (cs, a)
  | any (\l -> IntSet.member (negate l) us) (IntSet.toList us) = Nothing  -- complementary units: refuted
  | otherwise = unitPropagate (assignLits us cs) (IntSet.toList us ++ a)
  where
    us = IntSet.fromList [l | [l] <- cs]

assignLits :: IntSet.IntSet -> [Clause] -> [Clause]
assignLits us cs = [c' | Just c' <- map (foldr step (Just [])) cs]  -- unit subsumption and resolution, one pass per clause
  where
    step l r
      | IntSet.member l us = Nothing
      | IntSet.member (negate l) us = r
      | otherwise = (l :) <$> r

chooseVar :: [Clause] -> Maybe Var
chooseVar cs = case concat cs of
  [] -> Nothing
  ls -> Just (minimum (map abs ls))
