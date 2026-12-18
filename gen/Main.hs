module Main (main) where

import qualified Data.ByteString.Char8 as B
import SAT.DIMACS (renderDIMACS)
import SAT.Generate (randomKSAT)
import System.Environment (getArgs, getProgName)
import System.Exit (die)
import Text.Read (readMaybe)

main :: IO ()
main = do
  args <- getArgs
  case mapM readMaybe args of
    Just [k, n, m, seed] | 0 < k && k <= n && 0 <= m ->
      B.putStr (renderDIMACS (randomKSAT k n m seed))
    _ -> do
      pn <- getProgName
      die ("Usage: " ++ pn ++ " K N M SEED")
