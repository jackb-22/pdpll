module SAT.Verify
  ( verify
  , bruteForce
  ) where

import qualified Data.IntSet as IntSet
import Data.List (find)
import SAT.Types (Assignment, CNF (..))

verify :: CNF -> Assignment -> Bool
verify (CNF _ cs) a = consistent && all (any (`IntSet.member` s)) cs
  where
    s = IntSet.fromList a
    consistent = all (\l -> IntSet.notMember (negate l) s) a

bruteForce :: CNF -> Maybe Assignment
bruteForce cnf@(CNF n _) = find (verify cnf) (mapM (\v -> [v, negate v]) [1 .. n])  -- 2^n, lazily
