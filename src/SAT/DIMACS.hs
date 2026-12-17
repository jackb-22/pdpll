{-# LANGUAGE OverloadedStrings #-}

module SAT.DIMACS
  ( parseDIMACS
  , renderDIMACS
  ) where

import Control.Monad (when)
import Data.ByteString.Builder (char7, intDec, toLazyByteString)
import qualified Data.ByteString.Char8 as B
import SAT.Types (CNF (..))

parseDIMACS :: B.ByteString -> Either String CNF
parseDIMACS s = case body of
  h : rest | ["p", "cnf", v, c] <- B.words h -> do
    n <- int v
    m <- int c
    when (n < 0 || m < 0) (Left "negative count in header")
    cs <- traverse int (concatMap B.words rest) >>= clauses
    let k = length cs
    case [l | l <- concat cs, l > n || l < negate n] of
      l : _ -> Left ("literal " ++ show l ++ " exceeds " ++ show n ++ " variables")
      [] | k /= m -> Left ("clause count " ++ show k ++ ", header declares " ++ show m)
         | otherwise -> Right (CNF n cs)
  _ -> Left "missing header"
  where
    body = takeWhile (not . B.isPrefixOf "%")  -- '%' closes the formula, after satlib's custom
      [l | l <- map B.strip (B.lines s), not (B.null l), not (B.isPrefixOf "c" l)]
    int t = case B.readInt t of
      Just (k, r) | B.null r -> Right k
      _ -> Left ("bad token " ++ show t)
    clauses [] = Right []
    clauses ls = case break (== 0) ls of
      (c, _ : rest) -> (c :) <$> clauses rest
      _ -> Left "unterminated clause"

renderDIMACS :: CNF -> B.ByteString
renderDIMACS (CNF n cs) = B.toStrict (toLazyByteString (header <> foldMap clause cs))
  where
    header = "p cnf " <> intDec n <> char7 ' ' <> intDec (length cs) <> char7 '\n'
    clause c = foldMap (\l -> intDec l <> char7 ' ') c <> "0\n"
