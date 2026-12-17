module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import qualified Data.ByteString.Char8 as B
import GHC.Clock (getMonotonicTime)
import SAT.DIMACS
import SAT.DPLL
import SAT.Parallel
import SAT.Types
import System.Environment (getArgs, getProgName)
import System.Exit (ExitCode (..), die, exitWith)
import System.Timeout (timeout)
import Text.Printf (printf)

main :: IO ()
main = do
  args <- getArgs
  pn <- getProgName
  let usage = die ("Usage: " ++ pn ++ " (seq | par DEPTH) [--timeout SECONDS] FILE.cnf")
  (solver, rest) <- case args of
    "seq" : rest -> return (solve, rest)
    "par" : d : rest | [(k, "")] <- reads d -> return (solveParallel k, rest)
    _ -> usage
  (secs, file) <- case rest of
    ["--timeout", t, f] | [(s, "")] <- reads t -> return (s, f)
    [f] -> return (-1, f)
    _ -> usage
  cnf <- B.readFile file >>= either (\e -> die (file ++ ": " ++ e)) return . parseDIMACS
  t0 <- getMonotonicTime
  r <- timeout (secs * 1000000) (evaluate (force (solver cnf)))  -- a timeout is unknown, never unsat
  t1 <- getMonotonicTime
  let result = maybe Unknown (maybe Unsat Sat) r  -- outer nothing: time ran out; inner nothing: refuted
  case result of
    Sat m -> putStrLn "s SATISFIABLE" >> putStrLn (unwords ("v" : map show (m ++ [0])))
    Unsat -> putStrLn "s UNSATISFIABLE"
    Unknown -> putStrLn "s UNKNOWN"
  printf "c solve time %.3f s\n" (t1 - t0)
  exitWith (case result of
    Sat _ -> ExitFailure 10
    Unsat -> ExitFailure 20
    Unknown -> ExitSuccess)
