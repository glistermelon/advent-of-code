module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&))
import Data.Functor ((<&>))
import Data.List (isInfixOf, stripPrefix)
import Data.List.Extra (stripSuffix, replace)
import Data.List.Split (splitOn)
import Data.Maybe (fromJust)
import Numeric (showOct, readDec)
import qualified Data.Set as S
import Data.Set (Set)


data Button
    = Append Int
    | Multiply Int
    | Divide Int
    | Replace Int Int
    | Octalify
    | Backspace
    deriving Show


parseButton :: String -> Button
parseButton ('*' : n) = Multiply $ read n
parseButton ('/' : n) = Divide $ read n
parseButton "oct" = Octalify
parseButton "bksp" = Backspace
parseButton s
    | isInfixOf "->" s = do
        let ns = read <$> splitOn "->" s
        Replace (ns !! 0) (ns !! 1)
    | otherwise = Append $ read s



parseButtons :: String -> [Button]
parseButtons s = filter (/=' ') s
    & fromJust . stripPrefix "["
    & fromJust . stripSuffix "]"
    & splitOn "]["
        <&> parseButton


-- Source - https://stackoverflow.com/a/65053181
-- Posted by Joseph Sible-Reinstate Monica
-- Retrieved 2026-12-05, License - CC BY-SA 4.0
-- Thanks!
runReadS :: ReadS a -> String -> Maybe a
runReadS f s = case f s of
    [(x, "")] -> Just x
    _ -> Nothing


readDec' :: String -> Int
readDec' s = fromJust $ runReadS readDec s


applyButton :: Button -> Int -> Int
applyButton b x = case b of
    Append y -> readDec' $ (show x) ++ (show y)
    Multiply y -> x * y
    Divide y -> div x y
    Replace a z -> readDec' $ replace (show a) (show z) (show x)
    Octalify -> readDec' $ showOct x ""
    Backspace -> if x >= 10 then (readDec' $ init $ show x) else 0


applyButtonCapped :: Button -> Int -> Int
applyButtonCapped b x = do
    let y = applyButton b x
    if y < 10_000 then y else x


cartesianProduct :: [[a]] -> [[a]]
cartesianProduct [] = [[]]
cartesianProduct (xs : xss) = [ [x] ++ p | x <- xs, p <- cartesianProduct xss ]


reachableNumbers :: [Int -> Int] -> Set Int -> Set Int -> Set Int
reachableNumbers functions explored leaves =
    if length leaves == 0 then explored else do
        let newLeaves = S.difference
                (S.fromList [ f x | x <- S.toList leaves, f <- functions ])
                explored
        let newExplored = S.union explored newLeaves
        reachableNumbers functions newExplored newLeaves


part1 :: Text -> Int
part1 input = sum $ S.fromList $
    cartesianProduct (take 3 $ repeat $ applyButton <$> parseButtons (T.unpack input))
        <&> foldl' (\n b -> b n) 0


part2 :: Text -> Int
part2 input = sum $ reachableNumbers
        (applyButtonCapped <$> parseButtons (T.unpack input))
        (S.singleton 0)
        (S.singleton 0)


main :: IO ()
main = commonMain 5 part1 part2