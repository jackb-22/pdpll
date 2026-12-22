module Main (main) where

import Control.Concurrent (myThreadId, threadCapability)
import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Parallel.Strategies (parList, rdeepseq, using)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (asum)
import Data.IORef (atomicModifyIORef', newIORef, readIORef)
import Data.Maybe (isJust)
import GHC.Clock (getMonotonicTime)
import SAT.DIMACS (parseDIMACS)
import SAT.DPLL (chooseVar, dpll, unitPropagate)
import SAT.Types (CNF (..))
import System.Environment (getArgs, getProgName)
import System.Exit (die)
import System.IO.Unsafe (unsafePerformIO)
import Text.Printf (printf)
import Text.Read (readMaybe)

main :: IO ()
main = do
  args <- getArgs
  pn <- getProgName
  (d, f) <- case args of
    [n, f] | Just k <- readMaybe n, k >= (0 :: Int) -> return (k, f)
    _ -> die ("Usage: " ++ pn ++ " DEPTH FILE.cnf")
  CNF _ cs <- either (\e -> die (f ++ ": " ++ e)) return . parseDIMACS =<< B.readFile f
  ref <- newIORef []
  t0 <- getMonotonicTime
  let note x = atomicModifyIORef' ref (\xs -> (x : xs, ()))
      timed i (c, a) = unsafePerformIO $ do  -- a clock about dpll, read when the spark is run
        (h, _) <- threadCapability =<< myThreadId
        s <- getMonotonicTime
        note (i, h, s - t0, -1, False)
        r <- evaluate (force (dpll c a))
        e <- getMonotonicTime
        note (i, h, s - t0, e - t0, isJust r)
        return r
      results = zipWith timed [0 ..] (cubes d cs []) `using` parList rdeepseq
  _ <- evaluate (force (asum results))
  t1 <- getMonotonicTime
  putStrLn "cube,hec,start_s,finish_s,model"  -- finish -1: begun, and perhaps never ended
  readIORef ref >>= mapM_ row . reverse
  printf "answer,,,%.4f,\n" (t1 - t0)
  where
    row :: (Int, Int, Double, Double, Bool) -> IO ()
    row (i, h, s, e, m) = printf "%d,%d,%.4f,%.4f,%d\n" i h s e (fromEnum m)
    cubes k c a = case unitPropagate c a of  -- as in SAT.Parallel
      Nothing -> []
      Just (c', a') -> case chooseVar c' of
        Just v | k > 0 -> cubes (k - 1) ([v] : c') a' ++ cubes (k - 1) ([negate v] : c') a'
        _ -> [(c', a')]
