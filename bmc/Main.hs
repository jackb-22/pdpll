module Main (main) where

import BMC.Arbiter (arbiter, inputs, replay, sticky, unroll)
import SAT.DPLL (solve)
import System.Environment (getArgs, getProgName)
import System.Exit (die)
import Text.Read (readMaybe)

main :: IO ()
main = do
  args <- getArgs
  pn <- getProgName
  (step, k) <- case args of
    [d, n]
      | Just k <- readMaybe n, k >= 0
      , Just s <- lookup d [("arbiter", arbiter), ("sticky", sticky)] ->
        return (s, k)
    _ -> die ("Usage: " ++ pn ++ " (arbiter | sticky) CYCLES")
  case [(c, m) | c <- [0 .. k], Just m <- [solve (unroll step c)]] of
    [] -> putStrLn ("no double grant within " ++ show k ++ " cycles")
    (c, m) : _ -> do
      let is = inputs c m
          states = replay step is
          bit b = if b then '1' else '0'
      putStrLn "t rq gr p"
      mapM_ putStrLn
        [ unwords [show t, r, [bit g0, bit g1], [bit p]]
        | (t, r, (g0, g1, p)) <- zip3 [0 :: Int ..]
            ([[bit a, bit b] | (a, b) <- is] ++ ["--"])
            states
        ]
      if any (\(g0, g1, _) -> g0 && g1) states
        then putStrLn "double grant, confirmed by replay"
        else die "replay disagrees"
