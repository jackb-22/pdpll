module SAT.Types
  ( Var
  , Lit
  , Clause
  , Assignment
  , CNF (..)
  ) where

type Var = Int
type Lit = Int
type Clause = [Lit]
type Assignment = [Lit]

data CNF = CNF !Int [Clause] deriving (Show, Eq)
