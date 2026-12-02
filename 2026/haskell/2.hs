module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function (on)
import Data.Functor ((<&>))
import Data.Maybe (fromJust)
import Data.List (uncons, maximumBy)


waypointToMod6 :: Char -> Maybe Int
waypointToMod6 c = case c of
    'r' -> Just 0
    'o' -> Just 1
    'y' -> Just 2
    'g' -> Just 3
    'b' -> Just 4
    'v' -> Just 5
    _ -> Nothing


stepTo :: Int -> Int -> Int
stepTo from to
    | to > from = to - from
    | to <= from  = to + 6 - from
    | otherwise = 0


type RunProgram = Int -> [Int] -> Int


runProgram1 :: RunProgram
runProgram1 _ [] = 0
runProgram1 src dsts = do
    let (dst, moreDsts) = fromJust $ uncons dsts
    let steps = stepTo src dst
    steps + runProgram1 dst moreDsts


runProgram2 :: RunProgram
runProgram2 _ [] = 0
runProgram2 src dsts = do
    let optDst = maximumBy (compare `on` stepTo src) dsts
    let otherDsts = filter (/=optDst) dsts
    let optDstCount = length dsts - length otherDsts
    let firstSteps = stepTo src optDst
    let intermediateSteps = 6 * (optDstCount - 1)
    firstSteps + intermediateSteps + runProgram2 optDst otherDsts


runProgramCommon :: RunProgram -> Text -> Int
runProgramCommon runProgram input = do
    let program = T.unpack input
    let waypointsMod6 = program <&> fromJust . waypointToMod6
    runProgram 0 waypointsMod6


part1 :: Text -> Int
part1 = runProgramCommon runProgram1


part2 :: Text -> Int
part2 = runProgramCommon runProgram2


main :: IO ()
main = commonMain 2 part1 part2