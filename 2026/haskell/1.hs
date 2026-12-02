module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&))
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.Sort (sortOn)


sortedIdsAsc :: Text -> [Int]
sortedIdsAsc input = do
    let idList :: [Int] = T.split (=='\n') input & filter (\t -> T.length t > 0) <&> (read . T.unpack)
    let freqMap = foldl (\m i -> M.insertWith (+) i 1 m) (M.empty :: Map Int Int) idList
    M.toList freqMap & sortOn snd <&> fst


part1 :: Text -> Int
part1 input = sortedIdsAsc input & reverse & take 3 & product


part2 :: Text -> Int
part2 input = sortedIdsAsc input & take 3 & product


main :: IO ()
main = commonMain 1 part1 part2