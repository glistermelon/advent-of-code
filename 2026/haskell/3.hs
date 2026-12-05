module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Functor ((<&>))
import Data.Array (listArray, (!))
import Data.Ix (range)


data GridSpace = Tree | Ground
    deriving (Eq, Show)


add2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
add2 (a1, a2) (b1, b2) = (a1 + b1, a2 + b2)


squarePoints :: (Int, Int) -> [(Int, Int)]
squarePoints side1 = do
    let sides = take 3 $ iterate rotate $ add2 side1 (-1, -1)
            where rotate = \(x, y) -> (-y, x)
    foldl (\ps s -> ps ++ [add2 (last ps) s]) [(0, 0)] sides


solvePart :: Bool -> Text -> Int
solvePart isPart1 input = do
    let inputLines = T.split (=='\n') input <&> T.unpack
    let gridWidth = length $ inputLines !! 0
    let gridHeight = length inputLines
    let grid = listArray
            ((1, 1), (gridWidth, gridHeight))
            ([ if c == '#' then Tree else Ground | c <- concat inputLines ])
    let squares = filter
            (all $ \p -> inGridRange p && grid ! p == Tree)
            [
                squarePoints side1 <&> add2 origin
                | side1 <- range((0, 0), (gridWidth, gridHeight)),
                  fst side1 >= 2, ((isPart1 && snd side1 == 1) || (not isPart1 && snd side1 >= 1)),
                  origin <- range(((1, 1), (gridWidth, gridHeight))),
                  grid ! origin == Tree
            ]
            where
                inGridRange :: (Int, Int) -> Bool
                inGridRange (x, y) = x >= 1 && y >= 1 && x <= gridWidth && y <= gridHeight
    length squares


part1 :: Text -> Int
part1 = solvePart True


part2 :: Text -> Int
part2 = solvePart False


main :: IO ()
main = commonMain 3 part1 part2