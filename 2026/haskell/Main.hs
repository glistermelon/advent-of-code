module Main where

import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Function ((&))
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.Sort (sortOn)


readInput :: Int -> IO Text
readInput a = TIO.readFile $ "2026/inputs/" ++ (show a) ++ ".txt"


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
main = do
    input <- readInput 1
    putStrLn $ show $ part1 input
    putStrLn $ show $ part2 input