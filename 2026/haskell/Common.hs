module Common where

import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO


removeTrailingNewline :: Text -> Text
removeTrailingNewline text = do
    let unsnoc = T.unsnoc text
    case unsnoc of
        Just (truncated, '\n') -> truncated
        _ -> text


readInput :: Int -> IO Text
readInput a = removeTrailingNewline <$> (TIO.readFile $ "2026/inputs/" ++ (show a) ++ ".txt")


type Solution a = Text -> a


commonMain :: Show a => Show b => Int -> Solution a -> Solution b -> IO ()
commonMain dayNum part1 part2 = do
    input <- readInput dayNum
    putStrLn $ show $ part1 input
    putStrLn $ show $ part2 input