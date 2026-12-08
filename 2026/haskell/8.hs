module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.List (unfoldr)
import GHC.Num.Integer (integerToInt)


data Input = Input
    { pwSeed :: String,
      pwStart :: Int,
      pwLength :: Int
    }


parse :: Text -> Input
parse input = do
    let inputLines = T.unpack <$> T.lines input
    Input {
        pwSeed = (words $ inputLines !! 0) !! 1,
        pwStart = read $ (words $ inputLines !! 1) !! 2,
        pwLength = read $ (words $ inputLines !! 2) !! 2
    }


-- Thanks to https://wiki.haskell.org/Generic_number_type#squareRoot
squareRoot :: Integer -> Integer
squareRoot 0 = 0
squareRoot 1 = 1
squareRoot n =
   let twopows = iterate (^!2) 2
       (lowerRoot, lowerN) =
          last $ takeWhile ((n>=) . snd) $ zip (1:twopows) twopows
       newtonStep x = div (x + div n x) 2
       iters = iterate newtonStep (squareRoot (div n lowerN) * lowerRoot)
       isRoot r  =  r^!2 <= n && n < (r+1)^!2
   in (dropWhile (not . isRoot) iters) !! 0
   where
        (^!) :: Num a => a -> Int -> a
        (^!) x n' = x^n'


solve :: String -> Integer -> Char
solve seed i = if i < toInteger (length seed) then seed !! (integerToInt i) else do
    let seedLength = toInteger (length seed)
    let n = div (1 + squareRoot (1 + 8 * (i - seedLength))) 2
    let ni = div (n * (n - 1)) 2 + seedLength
    solve seed $ n - 1 + n - 1 - (i - ni)


part1 :: Text -> String
part1 input = do
    let parsed = parse input
    let generate = concat $ (pwSeed parsed) : unfoldr (\n -> Just (reverse $ take n $ drop (n - 1) generate, n + 1)) 1
    take (pwLength parsed) $ drop (pwStart parsed - 1) generate


part2 :: Text -> String
part2 input = do
    let parsed = parse input
    let start = toInteger (pwStart parsed) + 100000000000000 - 1
    solve (pwSeed parsed) <$> [start..(start + toInteger (pwLength parsed) - 1)]


main :: IO ()
main = commonMain 8 part1 part2