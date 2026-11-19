module SAT.Types
  ( Var
  , Lit
  , Clause
  , Assignment
  , CNF(..)
  , Result(..)
  ) where

type Var = Int
type Lit = Int
type Clause = [Lit]
type Assignment = [Lit]

data CNF = CNF
  { cnfVars    :: !Int
  , cnfClauses :: [Clause]
  } deriving (Show, Eq)

data Result = Sat Assignment | Unsat | Unknown
  deriving (Show, Eq)
