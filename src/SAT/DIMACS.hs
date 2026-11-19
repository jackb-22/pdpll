module SAT.DIMACS
  ( parseDIMACS
  , renderDIMACS
  ) where

import qualified Data.ByteString.Char8 as B
import SAT.Types

parseDIMACS :: B.ByteString -> Either String CNF
parseDIMACS = undefined

renderDIMACS :: CNF -> B.ByteString
renderDIMACS = undefined
