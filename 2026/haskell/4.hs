module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&))
import Data.Functor ((<&>))
import qualified Data.Set as S
import Data.List (find, uncons)
import Data.Maybe (fromJust)


data Instruction = Legible Char | Illegible
    deriving (Eq, Ord, Show)

type Barcode = [Instruction]

fromString :: String -> Barcode
fromString s = s <&> \c -> if c == '?' then Illegible else Legible c


takeInterval :: Int -> Int -> [a] -> [a]
takeInterval offset interval xs =
    if offset == 0 then
        case uncons xs of
            Just (firstX, moreXs) -> firstX : takeInterval 0 interval (drop (interval - 1) moreXs)
            Nothing -> []
    else takeInterval 0 interval $ drop offset xs


optimize :: Barcode -> Int
optimize barcode = do
    let minOptLength = max 1 $ length $ S.fromList barcode & S.delete Illegible
    fromJust $ (flip find) [minOptLength..(length barcode)] $ \interval ->
            (flip all) [0..(interval - 1)] $ \offset ->
                (takeInterval offset interval barcode & S.fromList & S.delete Illegible & length) <= 1


part1 :: Text -> Int
part1 input = sum $ optimize . fromString . T.unpack <$> T.split (=='\n') input


part2 :: Text -> Int
part2 input = optimize $ fromString $ T.unpack $ T.filter (/='\n') input


main :: IO ()
main = commonMain 4 part1 part2