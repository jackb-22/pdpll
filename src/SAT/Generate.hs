module SAT.Generate
  ( randomKSAT
  ) where

import Data.List (nub)
import SAT.Types
import System.Random (mkStdGen, randomRs, randoms, split)

randomKSAT :: Int -> Int -> Int -> Int -> CNF
randomKSAT k n m seed = CNF n [clause g | g <- take m (gens (mkStdGen seed))]  -- mitchell, selman and levesque (1992): k distinct variables, signs at even odds
  where
    gens g = let (g1, g2) = split g in g1 : gens g2  -- an endless supply of independent generators
    clause g = let (g1, g2) = split g in
      zipWith (\b v -> if b then v else negate v) (randoms g2) (take k (nub (randomRs (1, n) g1)))
