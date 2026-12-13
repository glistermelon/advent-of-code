module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Control.Arrow ((>>>))
import qualified Data.Set as S


data POp = POpAddConst Integer | POpSubFromConst Integer
data PCond = PCondNone | PCondLessThan Integer | PCondGreaterThan Integer


parseLine :: Text -> (POp, PCond)
parseLine line = do
    let ws = words $ T.unpack line
    let op = case ws !! 3 of
            "+" -> POpAddConst $ read $ ws !! 4
            "-" -> POpSubFromConst $ read $ ws !! 2
            other -> error $ "invalid operator " ++ other
    let cond =
            if length ws == 5 then
                PCondNone
            else case ws !! 7 of
                "<" -> PCondLessThan $ read $ ws !! 8
                ">" -> PCondGreaterThan $ read $ ws !! 8
                other -> error $ "invalid condition " ++ other
    (op, cond)


makeFunction :: (POp, PCond) -> Integer -> Integer
makeFunction (op, cond) = do
    let opFunc = case op of
            POpAddConst c -> (+c)
            POpSubFromConst c -> (c-)
    let condFunc = case cond of
            PCondNone -> const True
            PCondLessThan c -> (<c)
            PCondGreaterThan c -> (>c)
    \a -> if condFunc a then opFunc a else a


makeInverse :: (POp, PCond) -> Integer -> [Integer]
makeInverse (op, cond) y = do
    let opFunc = makeFunction (op, cond)
    let invFunc = case op of
            POpAddConst c -> (subtract c)
            POpSubFromConst c -> (c-)
    let x = invFunc y
    filter ((== y) . opFunc) [x, y]


removeDuplicates :: Ord a => [a] -> [a]
removeDuplicates as = S.toList $ S.fromList as


part1 :: Text -> Integer
part1 input = foldl1 (>>>) (makeFunction . parseLine <$> T.lines input) 2026


type Inversion = (Integer -> Integer, Integer)


binaryFindFirstGT :: Integer -> (Integer -> Integer) -> Integer -> Integer -> Integer
binaryFindFirstGT t f lo hi = do
    if f hi <= t then hi + 1
    else if f lo > t then lo
    else if hi - lo <= 1 then
        if f lo > t then lo else hi
    else do
        let m = (lo + hi) `div` 2
            fm = f m
        if fm > t then binaryFindFirstGT t f lo m
        else binaryFindFirstGT t f (m + 1) hi


binaryFindLastLT :: Integer -> (Integer -> Integer) -> Integer -> Integer -> Integer
binaryFindLastLT t f lo hi = do
    if f lo >= t then lo - 1
    else if f hi < t then hi
    else if hi - lo <= 1 then
        if f hi < t then hi else lo
    else do
        let m = (lo + hi) `div` 2
            fm = f m
        if fm < t then binaryFindLastLT t f m hi
        else binaryFindLastLT t f lo m


binaryFindFirstGTE :: Integer -> (Integer -> Integer) -> Integer -> Integer -> Integer
binaryFindFirstGTE t f lo hi = do
    if f hi < t then hi + 1
    else if f lo >= t then lo
    else if hi - lo <= 1 then
        if f lo >= t then lo else hi
    else do
        let m = (lo + hi) `div` 2
            fm = f m
        if fm >= t then binaryFindFirstGTE t f lo m
        else binaryFindFirstGTE t f (m + 1) hi


binaryFindLastLTE :: Integer -> (Integer -> Integer) -> Integer -> Integer -> Integer
binaryFindLastLTE t f lo hi = do
    if f lo > t then lo - 1
    else if f hi <= t then hi
    else if hi - lo <= 1 then
        if f hi <= t then hi else lo
    else do
        let m = (lo + hi) `div` 2
            fm = f m
        if fm <= t then binaryFindLastLTE t f m hi
        else binaryFindLastLTE t f lo m


filterGT :: Integer -> Inversion -> Inversion
filterGT _ (f, 0) = (f, 0)
filterGT t (f, n) = do
    let s = binaryFindLastLTE t f 0 (n - 1)
    (\i -> f $ i + s + 1, n - (s + 1))


filterLT :: Integer -> Inversion -> Inversion
filterLT _ (f, 0) = (f, 0)
filterLT t (f, n) = (f, binaryFindFirstGTE t f 0 (n - 1))


filterGTE :: Integer -> Inversion -> Inversion
filterGTE _ (f, 0) = (f, 0)
filterGTE t (f, n) = do
    let s = binaryFindLastLT t f 0 (n - 1)
    (\i -> f $ i + s + 1, n - (s + 1))


filterLTE :: Integer -> Inversion -> Inversion
filterLTE _ (f, 0) = (f, 0)
filterLTE t (f, n) = (f, binaryFindFirstGT t f 0 (n - 1))


reverseInv :: Inversion -> Inversion
reverseInv (f, n) = (\i -> f $ n - i - 1, n)


invert :: POp -> PCond -> Inversion -> Inversion

invert (POpAddConst a) PCondNone (f, n) = (\i -> (f i) - a, n)

invert (POpSubFromConst a) PCondNone (f, n) = (\i -> a - f (n - i - 1), n)

invert (POpSubFromConst a) (PCondGreaterThan b) inv = do
    let (lf, ln) = filterLTE b inv
    let (ryf, rn) = reverseInv $ filterLT (a - b) inv
    let rxf = \i -> a - ryf i
    (\i -> if i < ln then lf i else rxf (i - ln), ln + rn)

invert (POpSubFromConst a) (PCondLessThan b) inv = do
    let (lyf, ln) = reverseInv $ filterGT (a - b) inv
    let lxf = \i -> a - lyf i
    let (rf, rn) = filterGTE b inv
    (\i -> if i < ln then lxf i else rf (i - ln), ln + rn)
    

invert (POpAddConst a) (PCondLessThan b) inv = do
    let (lyf, ln) = filterLT (a + b) inv
    let lxf = \i -> (lyf i) - a
    let (rf, rn) = filterGTE b inv
    (\i -> if i < ln then lxf i else rf (i - ln), ln + rn)

invert (POpAddConst a) (PCondGreaterThan b) inv = do
    let (lf, ln) = filterLTE b inv
    let (ryf, rn) = filterGT (a + b) inv
    let rxf = \i -> (ryf i) - a
    (\i -> if i < ln then lf i else rxf (i - ln), ln + rn)
    

part2 :: Text -> Integer
part2 input = do
    let start = [2026]
    let (_, n) = foldl'
                (\inv' (op, cond) -> invert op cond inv')
                (\i -> start !! (fromInteger i), toInteger $ length start)
                (reverse $ parseLine <$> T.lines input)
    n


main :: IO ()
main = commonMain 11 part1 part2