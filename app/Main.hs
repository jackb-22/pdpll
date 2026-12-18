module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate, try)
import qualified Data.ByteString.Char8 as B
import GHC.Clock (getMonotonicTime)
import SAT.DIMACS (parseDIMACS)
import SAT.DPLL (solve)
import SAT.Parallel (solveParallel)
import SAT.Verify (verify)
import System.Environment (getArgs, getProgName)
import System.Exit (ExitCode (..), die, exitWith)
import System.IO.Error (ioeGetErrorString)
import System.Timeout (timeout)
import Text.Printf (printf)
import Text.Read (readMaybe)

main :: IO ()
main = do
  args <- getArgs
  pn <- getProgName
  let usage = die ("Usage: " ++ pn ++ " (seq | par DEPTH) [--timeout SECONDS] FILE.cnf")
  (solver, rest) <- case args of
    "seq" : rest -> return (solve, rest)
    "par" : d : rest | Just k <- readMaybe d, k >= 0 -> return (solveParallel k, rest)
    _ -> usage
  (secs, file) <- case rest of
    ["--timeout", t, f] | Just s <- readMaybe t, s > 0 -> return (s, f)
    [f] -> return (-1, f)
    _ -> usage
  s <- try (B.readFile file) >>= either (\e -> die (file ++ ": " ++ ioeGetErrorString e)) return
  cnf <- either (\e -> die (file ++ ": " ++ e)) return (parseDIMACS s)
  t0 <- getMonotonicTime
  r <- timeout (secs * 1000000) (evaluate (force (solver cnf)))  -- a timeout is unknown, never unsat
  t1 <- getMonotonicTime
  code <- case r of
    Just (Just m)
      | verify cnf m ->
          ExitFailure 10 <$ mapM_ putStrLn ["s SATISFIABLE", unwords ("v" : map show (m ++ [0]))]
      | otherwise -> die (file ++ ": internal error, model fails verification")
    Just Nothing -> ExitFailure 20 <$ putStrLn "s UNSATISFIABLE"
    Nothing -> ExitSuccess <$ putStrLn "s UNKNOWN"
  printf "c solve time %.3f s\n" (t1 - t0)
  exitWith code
