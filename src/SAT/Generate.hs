module SAT.Generate
  ( randomKSAT
  ) where

import Data.List (nub, unfoldr)
import SAT.Types (CNF (..))
import System.Random (mkStdGen, randomRs, randoms, split)

randomKSAT :: Int -> Int -> Int -> Int -> CNF
randomKSAT k n m seed = CNF n [clause g | g <- take m gens]  -- mitchell et al. (1992)
  where
    gens = unfoldr (Just . split) (mkStdGen seed)
    clause g = zipWith (\b v -> if b then v else negate v) (randoms g2) vs  -- k distinct variables
      where
        (g1, g2) = split g
        vs = take k (nub (randomRs (1, n) g1))
